extends TestCase
## Hazine odasının süslerini ve "aranıyor" afişlerini denetler: yerleri on şatoda da doğru, afişler ekibi gösteriyor.

const VISUALS := preload("res://visuals/visuals.tscn")
const DOOR_TOP := 3.0        # m, kapının açıklığı

var atmosphere: CastleAtmosphere
var _players: Dictionary[int, NetPlayer] = {}

func before_each() -> void:
	_players = Net.players.duplicate()
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")

func after_each() -> void:
	Net.players = _players

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _layout(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	return layout

func _crew(names: Array[String]) -> void:
	Net.players = {}
	for i in names.size():
		Net.players[i + 1] = NetPlayer.new(i + 1, names[i], i)

func test_every_treasury_has_a_seal_on_its_floor() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var rooms := Treasury.rooms(layout)
		check("%d. şatoda hazine odası yok" % day, not rooms.is_empty())
		var seals := Treasury.seals(layout)
		equal("%d. şatoda her odaya bir kakma" % day, seals.size(), rooms.size())
		for i in seals.size():
			var half := seals[i].basis.get_scale().x / 2.0
			var flat := Rect2(seals[i].origin.x, seals[i].origin.z, 0.0, 0.0).grow(half)
			check("%d. şatoda kakma küçük: %s m" % [day, half * 2.0], half > 1.2)
			check("%d. şatoda kakma duvara giriyor" % day, rooms[i].rect.grow(-LevelLayout.WALL).encloses(flat))
			check("%d. şatoda kakma döşemeye taşıyor" % day, FloorRugs.is_floor(layout, rooms[i], flat))
			check("%d. şatoda kakma yerde değil" % day, absf(seals[i].origin.y - rooms[i].floor_y()) < 0.1)

func test_no_rug_covers_the_seal() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for rug in FloorRugs.places(layout):
			check("%d. şatoda hazine kakmasının üstüne halı serilmiş" % day, layout.room_at(rug.origin) not in Treasury.ROOMS)

func test_velvet_hangs_along_the_treasury_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var swags := Treasury.swags(layout)
		check("%d. şatoda kadife az: %d" % [day, swags.size()], swags.size() >= 12)
		for spot in swags:
			var before := layout.room_at(spot * Vector3(0, -1.0, 0.3))
			check("%d. şatoda kadife hazine odasında değil: %s" % [day, spot.origin], before in Treasury.ROOMS)
			var behind := layout.room_at(spot * Vector3(0, -1.0, -Treasury.CORNICE - 0.3))
			check("%d. şatoda kadifenin ardında duvar yok: %s" % [day, spot.origin], behind != before)
			var low := (spot * Vector3(0, -TreasuryMesh.GATHER - TreasuryMesh.SAG.y - TreasuryMesh.FRINGE, 0)).y - layout.room_by_id(before).floor_y()
			check("%d. şatoda kadife kapının önüne iniyor: %s" % [day, low], low >= DOOR_TOP)
			var wide := spot.basis.get_scale().x
			check("%d. şatoda kadife çok esniyor: %s" % [day, wide], wide > 0.7 and wide < 1.4)
			for other in swags:
				var gap := spot.affine_inverse() * other.origin
				check("%d. şatoda kadifeler üst üste: %s" % [day, spot.origin], other == spot or absf(gap.z) > 0.1 or absf(gap.x) > TreasuryMesh.SPAN * 0.99)

func test_velvet_makes_room_for_loot() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for players in range(1, Tuning.MAX_PLAYERS + 1):
			layout.fit(players)
			var swags := Treasury.swags(layout)
			check("%d. şatoda %d kişiyle kadife az: %d" % [day, players, swags.size()], swags.size() >= 8)
			for spot in swags:
				for box in Treasury.shown_loot(layout):
					check("%d. şatoda %d kişiyle kadife eşyanın içinden geçiyor: %s" % [day, players, spot.origin], not box.intersects(spot * TreasuryMesh.SWAG))

func test_a_crown_hangs_only_from_high_ceilings() -> void:
	var hung := 0
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for spot in Treasury.crowns(layout):
			hung += 1
			var room := layout.room_by_id(layout.room_at(spot.origin))
			check("%d. şatoda taç hazine odasında değil" % day, room and room.id in Treasury.ROOMS)
			check("%d. şatoda taç alçakta" % day, spot.origin.y - room.floor_y() > 4.5)
			var cell := Vector3i(room.level + 1, floori(spot.origin.x / LevelLayout.CELL), floori(spot.origin.z / LevelLayout.CELL))
			check("%d. şatoda taç tavanın içinde" % day, room.voids.has(cell))
	check("hiçbir şatoda taç yok", hung >= 8)

func test_a_crown_marks_every_treasury_door() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var doors := layout.openings.filter(func(o: LevelLayout.Opening) -> bool:
			return o.edge == LevelLayout.Edge.DOOR and (o.a in Treasury.ROOMS) != (o.b in Treasury.ROOMS))
		var signs := Treasury.signs(layout)
		# Boy kapısının ortasında istenen boy yazar, çerçeveli kapının alınlığında şatonun figürü durur: taç onların iki yanındadır.
		var framed := Doorcases.places(layout, LevelLayout.Edge.DOOR)
		var wanted := 0
		for o: LevelLayout.Opening in doors:
			var own := signs.filter(func(spot: Transform3D) -> bool: return spot.origin.distance_to(o.pos) < 3.8)
			var outside := framed.any(func(spot: Transform3D) -> bool: return spot.origin.distance_to(o.pos) < 0.5 and layout.room_at(spot * Vector3(0, 1.0, 0.5)) not in Treasury.ROOMS)
			var pair := o.lock == GateFrame.LOCK or outside
			wanted += 2 if pair else 1
			equal("%d. şatoda hazine kapısının tacı: %s" % [day, o.pos], own.size(), 2 if pair else 1)
			for spot: Transform3D in own:
				var aside := Vector2(spot.origin.x - o.pos.x, spot.origin.z - o.pos.z).length()
				check("%d. şatoda taç yerinde değil: %s, ortadan %.2f m" % [day, o.pos, aside], aside > 1.0 if pair else aside < 0.4)
		equal("%d. şatoda her hazine kapısına taç" % day, signs.size(), wanted)
		for spot in signs:
			var ahead := (spot.basis.z * Vector3(1, 0, 1)).normalized()   # taç öne eğik durabilir
			check("%d. şatoda taç odanın içinde: %s" % [day, spot.origin], layout.room_at(spot.origin + ahead * 0.3 + Vector3.DOWN * 2.0) not in Treasury.ROOMS)

func test_treasuries_are_kept_tidy() -> void:
	var random := RandomNumberGenerator.new()
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var clutter: Array[Vector3] = [MouseHouse.place(layout, CastleThemes.for_day(day).id) * Vector3(0, 0.5, 0.5)]
		for spot in FloorLitter.places(layout, random):
			clutter.append(spot * Vector3(0, 0.5, 0))
		for spot in Cobwebs.corners(layout):
			clutter.append(spot * Vector3(1, -1, 1))
		var rooms := CeilingHangings.rooms_by_kind(layout, CastleThemes.for_day(day))
		for kind: CastleTheme.Hanging in rooms:
			for spot in CeilingHangings.places(layout, random, 0.6, rooms[kind]):
				clutter.append(spot * Vector3(0, -1, 0))
		for at in clutter:
			check("%d. şatoda hazine odası dağınık: %s" % [day, at], layout.room_at(at) not in Treasury.ROOMS)

func test_the_crown_replaces_the_hidden_light() -> void:
	var castle := _castle(1)
	atmosphere.dress(castle, 1)
	var crown := castle.global_transform * Treasury.crowns(castle.layout)[0].origin
	var near := atmosphere.lights.lamps().filter(func(lamp: OmniLight3D) -> bool: return lamp.global_position.distance_to(crown) < 2.0)
	equal("tacın ışığı bir tane", near.size(), 1)
	check("tacın ışığı gölge düşürüyor", near[0] not in atmosphere.lights._casters)

func test_posters_hang_on_free_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var sets := WantedPosters.places(layout, theme)
		equal("%d. şatoda iki takım yer" % day, sets.size(), 2)
		equal("%d. şatoda girişte herkese yer" % day, sets[0].size(), Tuning.MAX_PLAYERS)
		var size := LevelKit.bounds(StringName("props/%s" % theme.banner))
		var banners := WallHangings.banner_spots(layout, size)
		var paper := AABB(Vector3(-WantedPosters.SIZE.x / 2.0, -WantedPosters.SIZE.y / 2.0, 0.0), Vector3(WantedPosters.SIZE.x, WantedPosters.SIZE.y, 0.05))
		for k in sets.size():
			for spot: Transform3D in sets[k]:
				var room := layout.room_at(spot * Vector3(0, 0, 0.4))
				check("%d. şatoda afiş yanlış odada: %s" % [day, room], (room == &"guard") if k == 1 else (room != &"" and layout.room_by_id(room).open_sky))
				var box := spot * paper
				check("%d. şatoda afiş eşyanın ardında: %s" % [day, spot.origin], not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.box().intersects(box)))
				check("%d. şatoda afiş flamanın altında: %s" % [day, spot.origin], not banners.any(func(b: Transform3D) -> bool: return (b * size).intersects(box)))
				for other: Transform3D in sets[k]:
					var apart := other.origin.distance_to(spot.origin)
					check("%d. şatoda afişler üst üste: %s" % [day, apart], other == spot or apart > WantedPosters.SIZE.x * 0.98)

func test_posters_show_who_is_in_the_crew() -> void:
	_crew(["Ada", "Can", "Ece"])
	var castle := _castle(1)
	atmosphere.dress(castle, 1)
	var posters: WantedPosters = atmosphere.find_children("*", "WantedPosters", true, false)[0]
	for node in posters._nodes:
		equal("üç kişiye üç afiş", node.multimesh.visible_instance_count, 3)
	for sheet: WantedSheet in posters.find_children("*", "WantedSheet", true, false):
		equal("baskıda üç baş", sheet.find_children("*", "ThiefHead", true, false).size(), 3)
	var printed := posters._shown
	EventBus.lobby_changed.emit()
	equal("aynı ekip yeniden basılmaz", posters._shown, printed)
	Net.players[2].hat = 4
	EventBus.lobby_changed.emit()
	var sheet: WantedSheet = posters.find_children("*", "WantedSheet", true, false)[-1]
	var hats := sheet.find_children("*", "ThiefHead", true, false).map(func(head: ThiefHead) -> String: return head.hat.scene_file_path.get_file().get_basename())
	equal("afişteki başın şapkası askıdan seçilen", hats, [ThiefView.HATS[0], ThiefView.HATS[4], ThiefView.HATS[2]])
	Net.players.erase(3)
	EventBus.lobby_changed.emit()
	for node in posters._nodes:
		equal("ayrılanın afişi iner", node.multimesh.visible_instance_count, 2)
	check("ayrılan hâlâ aranıyor", not posters._shown.contains("Ece"))

func test_posters_are_printed_again_in_the_new_language() -> void:
	_crew(["Ada"])
	var castle := _castle(1)
	atmosphere.dress(castle, 1)
	var posters: WantedPosters = atmosphere.find_children("*", "WantedPosters", true, false)[0]
	var before := posters.find_children("*", "WantedSheet", true, false).size()
	var locale := TranslationServer.get_locale()
	TranslationServer.set_locale("en" if locale.begins_with("tr") else "tr")
	await frames(1)
	equal("yeni dilde yeni baskı", posters.find_children("*", "WantedSheet", true, false).size(), before + 1)
	TranslationServer.set_locale(locale)
	await frames(1)

func test_the_reward_grows_with_the_loot() -> void:
	_crew(["Ada", "Can"])
	var book := get_tree().get_first_node_in_group(Bounties.GROUP) as Bounties
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	equal("başta ödül", book.of("Can"), Bounties.START)
	EventBus.item_picked_up.emit(4, 1)
	EventBus.item_dropped.emit(4, Vector3.ZERO)
	EventBus.item_picked_up.emit(4, 2)
	EventBus.item_secured.emit(4, 300)
	equal("arabaya atan kazanır", book.of("Can"), Bounties.START + 300)
	equal("ilk taşıyan değil", book.of("Ada"), Bounties.START)
	EventBus.item_secured.emit(4, 300)
	equal("geri gelene yeniden anlatılan sayılmaz", book.of("Can"), Bounties.START + 300)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	EventBus.item_secured.emit(4, 500)
	equal("dünkü eşyanın numarası bugün sayılmaz", book.of("Can"), Bounties.START + 300)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 1)
	equal("yeni oyunda sıfırlanır", book.of("Can"), Bounties.START)

func test_poster_texts_are_in_both_languages() -> void:
	for code: String in UiSettings.LANGUAGES:
		var texts := load("res://ui/lang/%s.po" % code) as Translation
		for key: StringName in [&"POSTER_WANTED", &"POSTER_REWARD"]:
			check("%s içinde %s yok" % [code, key], String(texts.get_message(key)) != "")
