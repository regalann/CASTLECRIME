extends TestCase
## Alma, envanter, bırakma, kırılma, arabaya koyma ve süt; gerçek şatoda.

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func test_every_marker_becomes_an_item() -> void:
	var loot := stage.level.markers(LevelMarker.Kind.LOOT)
	for m in loot:
		var i := stage.interaction.items.item(1 + m.id)
		check("%s kurulmadı" % m.tag, i != null)
		if i:
			near("%s tutma yüksekliği" % m.tag, i.grab_point().y, m.global_position.y, 0.001)
			equal("%s değeri" % m.tag, i.value, m.value)
			check("%s çok büyük: %s" % [m.tag, i.size], i.size.x < 2.0 and i.size.y < 2.5)
	check("süt yok", stage.bait() != null)
	await frames(20)
	check("dokunulmayan eşya ses çıkardı", stage.seen(&"noise_made").filter(
			func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.ITEM).is_empty())

func test_take_low_item() -> void:
	var i := stage.low_item()
	equal("alınamıyor (%s)" % i.tag, await stage.grab(me, i), &"")
	equal("durum", i.state, GameItem.State.HELD)
	equal("cepte", stage.interaction.items.held(1, 0), i)
	equal("alma haberi", stage.seen(&"item_picked_up"), [[i.item_id, 1]])
	equal("envanter haberi", stage.seen(&"inventory_changed").back(), [1, [i.tag, &"", &"", &"", &"", &""] as Array[StringName], 0])
	check("eldeki eşya itilebiliyor", i.collision_layer == 0 and i.freeze)
	equal("başkası elden alıyor", stage.offer_for(friend, stage.key_of(i)), null)

func test_high_item_needs_a_friend() -> void:
	var i := stage.high_item()
	var needed := i.grab_point().y - Tuning.REACH_ABOVE_HEAD
	equal("normal boy", await stage.grab(me, i), InteractOffer.TOO_HIGH)
	near("istenen boy", stage.offer_for(me, stage.key_of(i)).needed_height, needed - InteractRules.floor_under(me), 0.02)
	equal("alınmamış olmalı", i.state, GameItem.State.RESTING)
	# Zıplayarak denemek: hiçbir karede alınamaz.
	var got := false
	me.wants_jump = true
	for f in 60:
		await frames(1)
		stage.interaction.request_interact(1, stage.key_of(i))
		got = got or i.state != GameItem.State.RESTING
	me.wants_jump = false
	check("zıplayınca alınıyor", not got)
	# Arkadaş boy verince alınır; toplam boy değişmez.
	await frames(30)
	var side := InteractRules.forward(me).cross(Vector3.UP)
	for direction: Vector3 in [side, -side, -InteractRules.forward(me)]:
		friend.teleport(me.global_position + direction * 1.1)
		await frames(3)
		if TransferRules.connected(friend, me, Tuning.TRANSFER_RANGE):
			break
	EventBus.height_give_requested.emit(2, 1)
	for f in 600:
		await frames(1)
		if me.body_height >= needed:
			break
	EventBus.height_give_requested.emit(2, 0)
	await frames(10)
	near("takımın boyu", stage.transfer.total_height(), Tuning.HEIGHT_BASE * 2.0, 0.001)
	stage.interaction.request_interact(1, stage.key_of(i))
	equal("uzayınca alınır (%.2f / %.2f)" % [me.height, needed], i.state, GameItem.State.HELD)
	equal("kısalan veren hâlâ yetişemez", stage.interaction.items.held(2, 0), null)

## Boy istemenin yerini hiçbir şey tutmaz: arkadaşın veya bir eşyanın üstü zemin sayılmaz.
func test_standing_on_things_does_not_extend_reach() -> void:
	stage.set_height(friend, Tuning.HEIGHT_MIN)
	await frames(60)
	me.teleport(friend.global_position + Vector3.UP * (friend.body_height + 0.02))
	await frames(10)
	check("arkadaşın üstünde durmuyor", me.global_position.y > friend.body_height - 0.1)
	check("arkadaşın üstü zemin sayılıyor", is_nan(InteractRules.floor_under(me)))
	me.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[2].global_position)
	await frames(10)
	near("yerde duran", InteractRules.floor_under(me), me.global_position.y, 0.05)

func test_pockets_and_hands() -> void:
	var tags: Array[StringName] = []
	for n in InteractTuning.POCKETS:
		var i := stage.low_item()
		equal("%d. küçük eşya" % (n + 1), await stage.grab(me, i), &"")
		tags.append(i.tag)
	equal("bütün cepler dolu", stage.hold_check(me).size(), InteractTuning.POCKETS)
	await frames(2)
	equal("hepsi şıngırdar", me.pocket_load, InteractTuning.POCKETS)
	equal("arkadaşınınki boş", friend.pocket_load, 0)
	equal("bir fazlası", await stage.grab(me, stage.low_item()), InteractOffer.POCKETS_FULL)
	var big := stage.large_item()
	equal("büyük eşya ele alınır", await stage.grab(me, big), &"")
	equal("ellerde", stage.interaction.items.held(1, InteractTuning.HANDS), big)
	await frames(2)
	near("ağırlık yavaşlatır", me.carried_mass, big.mass)
	equal("eldeki şıngırdamaz", me.pocket_load, InteractTuning.POCKETS)
	var second := stage.large_item()
	if second:
		equal("iki büyük birden", await stage.grab(me, second), InteractOffer.HANDS_FULL)
	stage.interaction.request_drop(1)
	await frames(3)
	equal("önce eldeki bırakılır", stage.hold_check(me).size(), InteractTuning.POCKETS)
	near("yük kalkar", me.carried_mass, 0.0)
	stage.interaction.request_select(1, 1)
	equal("seçilen cep", stage.interaction.items.active_item(1).tag, tags[1])
	stage.interaction.request_drop(1)
	await frames(2)
	equal("seçilen bırakıldı", stage.interaction.items.held(1, 1), null)
	equal("boşalan cebe yenisi girer", stage.interaction.items.free_slot(1, false), 1)

func test_swimmer_drops_the_large_item() -> void:
	var small := stage.low_item()
	await stage.grab(me, small)
	var big := stage.large_item()
	equal("büyük eşya ele alınır", await stage.grab(me, big), &"")
	var pool := WaterZone.new()
	pool.size = Vector3(20, 4, 20)
	pool.target_depth = Tuning.HEIGHT_BASE + 0.5
	pool.position = me.global_position
	stage.add_child(pool)
	for f in 300:
		await frames(1)
		if me.is_swimming():
			break
	check("yüzmüyor", me.is_swimming())
	await frames(2)
	equal("yalnızca büyük eşya düşer", stage.hold_check(me), [small])

func test_put_down_is_safe_and_throw_breaks() -> void:
	var i := stage.fragile_item()
	equal("alınır", await stage.grab(me, i), &"")
	me.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)
	stage.log.clear()
	stage.interaction.request_drop(1)
	await frames(90)
	equal("yavaşça bırakınca değeri kalır", i.value, i.first_value)
	equal("ses çıkmaz", stage.seen(&"noise_made").filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.ITEM).size(), 0)
	check("önünde duruyor", i.global_position.distance_to(me.global_position) < 1.5)
	equal("geri alınır", await stage.grab(me, i), &"")
	stage.log.clear()
	stage.interaction.request_use(1, Vector3(0, 0.3, -1).rotated(Vector3.UP, me.rotation.y))
	await frames(120)
	check("fırlatınca uzağa gider: %.1f m" % i.global_position.distance_to(me.global_position),
			i.global_position.distance_to(me.global_position) > 2.0)
	check("kırılır: %d / %d" % [i.value, i.first_value], i.value < i.first_value and i.value > 0)
	check("ses çıkar", not stage.seen(&"noise_made").filter(func(n: Array) -> bool: return n[2] == EventBus.NoiseKind.ITEM).is_empty())
	equal("kırılma haberi", stage.seen(&"item_broken").back(), [i.item_id, i.value])

func test_nothing_goes_through_walls() -> void:
	var i := stage.low_item()
	await stage.grab(me, i)
	# Duvarın dibinde, duvara bakarken bırakmak ve fırlatmak.
	var room: Rect2 = stage.level.layout.room_by_id(&"treasury").rect if stage.level.layout.room_by_id(&"treasury") else Rect2()
	if not room.has_area():
		check("hazine odası yok, atlandı", true)
		return
	me.teleport(Vector3(room.position.x + 2.2, 0.02, room.end.y - 0.55))
	me.rotation.y = PI  # güney duvarına
	await frames(5)
	for n in 6:
		if n % 2:
			stage.interaction.request_use(1, Vector3(0.0, -0.1, 1.0))
		else:
			stage.interaction.request_drop(1)
		await frames(50)
		check("eşya duvardan geçti: %s" % i.global_position, room.grow(0.05).has_point(Vector2(i.global_position.x, i.global_position.z)))
		if i.state == GameItem.State.LOOSE:
			await stage.grab(me, i)
			me.teleport(Vector3(room.position.x + 2.2, 0.02, room.end.y - 0.55))
			me.rotation.y = PI
			await frames(3)

func _van() -> Vector3:
	return stage.level.to_global(stage.level.layout.extraction.get_center() * Vector3(1, 0, 1))

## Arabanın yanında, alanın kenarından `outside` kadar dışarıda (içerideyse eksi); arabaya döner.
func _beside_van(outside: float) -> void:
	me.teleport(_van() + Vector3(stage.level.layout.extraction.size.x * 0.5 + outside, 0.05, 0.0))
	me.rotation.y = PI / 2.0
	await frames(5)

func test_loading_the_van() -> void:
	var a := stage.low_item()
	await stage.grab(me, a)
	var b := stage.low_item()
	await stage.grab(me, b)
	var milk := stage.bait()
	await stage.grab(me, milk)
	check("arabadan uzakta yükleme önerilmez", stage.offer_for(me, &"van:0") == null)
	await _beside_van(-0.3)
	var o := stage.offer_for(me, &"van:0")
	check("yükleme önerisi yok", o != null)
	if o == null:
		return
	equal("toplam değer", o.value, a.value + b.value)
	stage.interaction.request_interact(1, &"van:0")
	await frames(2)
	equal("sayılanlar", stage.seen(&"item_secured"), [[a.item_id, a.value], [b.item_id, b.value]])
	equal("süt cepte kalır", stage.hold_check(me), [milk])
	await frames(2)
	equal("süt şıngırdamaz", me.pocket_load, 0)
	# Fırlatarak da olur.
	var c := stage.low_item()
	await stage.grab(me, c)
	await _beside_van(1.5)
	check("uzaktan yükleme önerilmez", stage.offer_for(me, &"van:0") == null)
	stage.log.clear()
	stage.interaction.request_use(1, (_van() + Vector3.UP - me.global_position).normalized())
	await frames(150)
	equal("fırlatılan sayılır", stage.seen(&"item_secured"), [[c.item_id, c.value]])

func test_milk_goes_in_front_of_the_cat() -> void:
	var milk := stage.bait()
	equal("süt alınır", await stage.grab(me, milk), &"")
	var cats := get_tree().get_nodes_in_group(&"level_cat_bed")
	var bed: Vector3 = cats[0].global_position if cats else _van()
	check("kedinin yanında yer yok", await stage.stand_by(me, bed, 1.2, 2.2))
	stage.interaction.request_use(1, InteractRules.forward(me))
	await frames(2)
	var placed := stage.seen(&"bait_placed")
	equal("yem haberi", placed.size(), 1)
	if placed.is_empty():
		return
	equal("türü", placed[0][1], &"milk")
	check("kediye yakın: %.2f m" % bed.distance_to(placed[0][2]), bed.distance_to(placed[0][2]) < me.global_position.distance_to(bed))
	near("yerde", placed[0][2].y, 0.0, 0.15)
	equal("durum", milk.state, GameItem.State.PLACED)
	equal("cep boşaldı", stage.hold_check(me).size(), 0)
	equal("geri alınamaz", stage.offer_for(me, stage.key_of(milk)), null)
	EventBus.bait_finished.emit(milk.item_id)
	equal("kap boşalır", milk.state, GameItem.State.EMPTY)

func test_forced_drop_and_leaving() -> void:
	var a := stage.low_item()
	await stage.grab(me, a)
	var b := stage.low_item()
	await stage.grab(me, b)
	EventBus.drop_forced.emit(1)
	await frames(60)
	equal("yalnızca eldeki düşer", stage.hold_check(me), [a])
	equal("düşen yerde", b.state, GameItem.State.LOOSE)
	EventBus.player_left.emit(1)
	me.free()
	await frames(5)
	equal("çıkanın eşyası kaybolmaz", a.state, GameItem.State.LOOSE)

func test_only_during_heist() -> void:
	var i := stage.low_item()
	await stage.stand_by(me, i.grab_point())
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	stage.interaction.request_interact(1, stage.key_of(i))
	equal("soygun bitince alınmaz", i.state, GameItem.State.RESTING)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await frames(2)
	equal("yeni günde eski eşyalar silinir", stage.interaction.items.all().size(), 0)
