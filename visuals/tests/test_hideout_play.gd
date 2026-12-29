extends TestCase
## Üste olup bitenin görüntüsünü denetler: kâğıt masasının üstü, hatıra duvarı, alışveriş, dart isabeti.

const PLACE := Transform3D(Basis(Vector3.UP, 0.5), Vector3(3.0, 0.1, -2.0))
const FELT := 0.62    # m, kâğıtların taşmayacağı yarıçap

func after_each() -> void:
	Trophies.seen = -1
	for child in get_children():
		child.free()

func _station(tag: StringName, model: String) -> LevelMarker:
	var marker := LevelMarker.new()
	marker.kind = LevelMarker.Kind.STATION
	marker.tag = tag
	marker.model = (load("res://assets/hideout/%s.glb" % model) as PackedScene).instantiate() as Node3D
	add_child(marker)
	marker.add_child(marker.model)
	marker.global_transform = PLACE
	marker.add_to_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION])
	return marker

func _start(game: StringName, players: Array[int]) -> TableCards:
	_station(&"cards", "card_table")
	var table := CardTable.new()
	table._rng.seed = 7
	add_child(table)
	table.set_process(false)
	var cards := TableCards.new()
	add_child(cards)
	cards.setup(null, null)
	table.ask(&"look")
	for i in players.size():
		table.answer(players[i], &"sit", i)
	table.answer(players[0], game)
	return cards

func _play(cards: TableCards) -> void:
	cards.table._play(cards.table._game.suggest())
	cards.table._send_all()

func _pass(cards: TableCards, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		cards._process(1.0 / 60.0)

## Kâğıtlar keçenin üstünde mi, hiçbiri masaya gömülmüyor mu?
func _astray(cards: TableCards) -> int:
	var pile := cards._spots[&"pile"].origin
	return cards._papers.values().filter(func(paper: TableCards.Paper) -> bool:
		var off := paper.node.position - pile
		return Vector2(off.x, off.z).length() > FELT or off.y < 0.0005 or off.y > 0.12).size()

# ---- Kâğıt masası -------------------------------------------------------------------

func test_the_table_shows_every_card_of_a_whole_game() -> void:
	for game: StringName in CardTable.GAMES:
		var cards := _start(game, [1, 2, 3])
		var table := cards.table
		var batak := game == &"batak"
		var wrong := 0
		var lost := 0
		while not table._game.is_over():
			_play(cards)
			var middle: Array = table.view.table.trick if batak else table.view.table.pile.slice(-TableCards.SHOWN)
			var shown := cards._papers.keys()
			shown.sort()
			middle.sort()
			wrong += int(shown != middle)
			_pass(cards, TableCards.FLY + 0.05)
			lost += _astray(cards)
		equal("%s: ortadaki kâğıtlar oyundakinden farklı" % game, wrong, 0)
		equal("%s: kâğıt masadan taşıyor" % game, lost, 0)
		_pass(cards, TableCards.HOLD + TableCards.FLY * 2.0 + 0.1)
		check("%s: alınan kâğıtlar ortada kaldı" % game, cards._leaving.is_empty() and cards._papers.is_empty())
		var won := 0
		for packet in cards._won:
			won += roundi(packet.scale.y * Cards.COUNT) if packet.visible else 0
		equal("%s: kazanılan kâğıtlar" % game, won, Cards.COUNT)
		var party := cards.find_children("*", "GPUParticles3D", true, false)
		check("%s: kazanan kutlanmıyor" % game, not party.is_empty())
		check("%s: ortadaki kâğıtların önünde efekt" % game, party.all(func(p: GPUParticles3D) -> bool:
			var off := p.position - cards._spots[&"pile"].origin
			return Vector2(off.x, off.z).length() > 0.25))
		table._clear()
		table._send_all()
		await get_tree().process_frame
		check("%s: boşalan masada kâğıt kaldı" % game, cards.get_children().all(func(thing: Node) -> bool: return thing is GPUParticles3D or not (thing as Node3D).visible))
		after_each()

func test_the_last_card_stays_a_moment_before_it_is_taken() -> void:
	var cards := _start(&"batak", [1, 2, 3])
	_pass(cards, 2.0)
	equal("dağıtılan kâğıtlar havada kaldı", cards._leaving.size(), 0)
	while (cards.table.view.table.last as Dictionary).is_empty():
		_play(cards)
	equal("son elin kâğıtları", cards._leaving.filter(func(paper: TableCards.Paper) -> bool: return paper.wait > TableCards.HOLD * 0.5).size(), 4)
	_pass(cards, TableCards.HOLD * 0.8)
	equal("beklemeden kalktı", cards._leaving.size(), 4)
	var winner: int = cards.table.view.table.last.winner
	_pass(cards, TableCards.HOLD)
	for chair in CardTable.CHAIRS:
		equal("%d. sandalyenin önü" % chair, cards._won[chair].visible, cards.table.view.chairs[winner] == chair)

## Oyunun ortasında gelen, masayı olduğu gibi bulur; hiçbir kâğıt yeniden uçmaz.
func test_a_latecomer_finds_the_table_as_it_is() -> void:
	var first := _start(&"pisti", [1, 2])
	for i in 3:
		_play(first)
	var late := TableCards.new()
	add_child(late)
	late.setup(null, null)
	equal("ortadakiler", late._papers.size(), mini(first.table.view.table.pile.size(), TableCards.SHOWN))
	check("eski kâğıtlar yeniden uçuyor", late._leaving.is_empty() and late._papers.values().all(func(paper: TableCards.Paper) -> bool: return paper.age >= TableCards.FLY))

func test_a_plain_table_stays_empty() -> void:
	var marker := _station(&"cards", "card_table")
	marker.model.free()
	marker.model = Node3D.new()
	marker.add_child(marker.model)
	add_child(CardTable.new())
	var cards := TableCards.new()
	add_child(cards)
	cards.setup(null, null)
	equal("yerleri olmayan masaya kâğıt kondu", cards.get_child_count(), 0)

# ---- Hatıra duvarı ------------------------------------------------------------------

func _wall() -> Trophies:
	var wall := Trophies.new()
	add_child(wall)
	wall.setup(null, null)
	return wall

func test_trophies_follow_the_castles() -> void:
	var marker := _station(&"trophies", "trophy_wall")
	var wall := _wall()
	wall.show_state({ "castle": 4, "open": 4 })
	equal("geçilen şatoların hatırası", wall.pieces.size(), 3)
	check("eskiler yeniymiş gibi geliyor", wall.pieces.all(func(piece: Node3D) -> bool: return piece.visible))
	for i in 3:
		var slot := marker.model.find_child("slot_%d" % (i + 1), true, false) as Node3D
		check("%d. hatıra yerinde değil" % (i + 1), wall.pieces[i].global_position.distance_to(slot.global_position) < 0.001)
	wall.show_state({ "castle": 1, "open": 1 })
	equal("yeni oyunda hatıralar kaldı", wall.pieces.size(), 0)
	wall.show_state({ "castle": 1, "open": 10, "passed": 10 })
	equal("on şato da geçilince", wall.pieces.size(), 10)

## Üs her soygundan sonra baştan kurulur; yeni parça yine de sonradan gelir.
func test_a_new_trophy_arrives_with_a_sparkle() -> void:
	_station(&"trophies", "trophy_wall")
	_wall().show_state({ "open": 2 })
	var wall := _wall()
	wall.show_state({ "open": 3 })
	check("eski parça gelmedi", wall.pieces[0].visible)
	check("yeni parça beklemeden kondu", not wall.pieces[1].visible)
	await get_tree().create_timer(Trophies.ARRIVES + Trophies.FALL + 0.2).timeout
	check("yeni parça yerine gelmedi", wall.pieces[1].visible and wall.pieces[1].position.distance_to(wall._slots[1].origin) < 0.001)
	check("yeni parça parlamıyor", not wall.pieces[1].find_children("*", "GPUParticles3D", true, false).is_empty())

## Üs, haberi daha kurulmadan alır.
func test_the_hideout_remembers_the_news() -> void:
	var visuals: Node3D = preload("res://visuals/visuals.tscn").instantiate()
	add_child(visuals)
	var air: CastleAtmosphere = visuals.get_node(^"Atmosphere")
	EventBus.hideout_changed.emit({ "castle": 6, "open": 7, "upgrades": { &"felt_soles": 1 }, "tools": [] })
	var base: Level = (load("res://levels/castles/hideout.tscn") as PackedScene).instantiate()
	base.day = Castles.HIDEOUT
	add_child(base)
	EventBus.castle_ready.emit(Castles.HIDEOUT)
	var land := air.find_children("*", "Countryside", true, false)[0] as Countryside
	equal("gecenin şatosu ufukta yok", land._castle.find_children("*", "MeshInstance3D", true, false).size(), 2)
	equal("alınmış geliştirme yeniden kutlanıyor", air._shopping.get_child_count(), 0)
	EventBus.session_ended.emit(&"")
	EventBus.hideout_changed.emit({ "castle": 1, "open": 1 })
	check("üs yokken haber hata verdi", air._trophies == null)

# ---- Alışveriş ve dart --------------------------------------------------------------

func test_buying_sparkles_where_it_was_bought() -> void:
	var bench := _station(&"bench", "workbench")
	var sparks := ShoppingSparks.new()
	add_child(sparks)
	sparks.setup(null, null)
	sparks.show_state({ "upgrades": { &"felt_soles": 1 }, "tools": [] }, true)
	equal("üs kurulurken kıvılcım", sparks.get_child_count(), 0)
	sparks.show_state({ "upgrades": { &"felt_soles": 1 }, "tools": [&"milk"] }, false)
	equal("raf yokken alınan alet", sparks.get_child_count(), 0)
	sparks.show_state({ "upgrades": { &"felt_soles": 1, &"tool_rack": 1 }, "tools": [&"milk"] }, false)
	var slot := bench.model.find_child("slot_2", true, false) as Node3D
	check("alınan geliştirmede kıvılcım yok", sparks.get_child_count() > 0)
	for p: Node3D in sparks.get_children():
		check("kıvılcım başka yerde: %s" % p.global_position, p.global_position.distance_to(slot.global_position) < ShoppingSparks.ABOVE + 0.05)

## Puan da konfeti de tahtanın önünü kapatmaz.
func test_darts_show_their_points() -> void:
	var board := _station(&"dart", "dart_board")
	var hits := DartHits.new()
	add_child(hits)
	hits.setup(null, null)
	var bull := (board.model.find_child("bull", true, false) as Node3D).global_transform
	var numbers := func() -> Array: return hits.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	hits.show_hit(bull * Vector3(-0.8, 0.0, 0.0), 0)
	equal("ıskalayan okun puanı", numbers.call().size(), 0)
	hits.show_hit(bull.origin, 18)
	hits.show_hit(bull.origin, DartHits.BULL)
	equal("yeni puan eskisinin yerine geçer", numbers.call().map(func(number: MeshInstance3D) -> String: return (number.mesh as TextMesh).text), ["50"])
	await get_tree().create_timer(0.5).timeout
	var number: MeshInstance3D = numbers.call()[0]
	var frame := board.model.global_transform * LevelKit.bounds(&"hideout/dart_board")
	var written := number.global_transform * number.get_aabb()
	check("puan çerçevenin üstüne biniyor: %s, %s" % [written.position.y, frame.end.y], written.position.y > frame.end.y)
	for p: GPUParticles3D in hits.find_children("*", "GPUParticles3D", true, false):
		var at := bull.affine_inverse() * p.global_position
		var dust := at.length() < 0.01 and p.amount <= 3
		check("tahtanın önünde efekt: %s" % at, dust or absf(at.x) > DartHits.FRAME.x)
	await get_tree().create_timer(DartHits.LIFE + 0.3).timeout
	equal("puan havada kaldı", numbers.call().size(), 0)
