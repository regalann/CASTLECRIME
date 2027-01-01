class_name Dungeon
extends FinaleStage
## Kaybedilen soygunun son sahnesi: ekip boy sırasına dizilmiş, aynı hücrenin parmaklığına yapışmış; sahip karşılarında
## güler, sonra esneyerek yatağına döner. En uzunları duvardaki anahtarlara uzanır durur, yetişemez.
## Parmaklık z=0'dadır, hücre -Z, koridor +Z yanındadır.

## Çekimlerin başladığı anlar (sn): yüzlerin önünden uzundan kısaya, hücreden sahibe, sonra uzaktan.
const SHOTS: Array[float] = [0.0, 2.8, 4.9]
const DEEP := 8.0          # m, hücrenin arka duvarından koridorun karşı duvarına yarısı
const STANDING_AT := -0.46 # m, parmaklığın arkasındakiler
const ROW := 3.1           # m, sıranın en çok eni; sığmayan sıkışır, araya giren bir adım geride durur
const HEADROOM := 3.15     # m, bundan uzunu iki büklümdür; kapının üstünden geçen demirin altından bakar
const CLEAR := 0.75        # m
const TALLEST := 4.4       # m, hücreye bundan uzunu sığmaz; dev bu boyda gösterilir
## Yüzünün ortası bu aralıklarda (m) kalanı kapının direkleri örter; ince demirler örtmez, başı sallandıkça gözleri açılır.
const POSTS: Array[Vector2] = [Vector2(-1.00, -0.58), Vector2(0.46, 0.98)]
const LOCK := Rect2(0.30, 1.00, 0.20, 0.50)   # m, kapıdaki kilidin örttüğü yüzler: genişliği ve yüksekliği
const DOOR_HALF := 0.76    # m, kapının ortasından direğine
const RAIL := 1.27         # m, kapının ortasındaki yatay demir
const SIDE_RAIL := 1.50    # m, kapının yanlarındaki
const EYES := 0.09         # m, yüzün ortasından gözlere
const PEEK := 0.14         # m, gözü yatay demire bundan yakın olan göremez
const WALL_AT := 1.74      # m, hücrenin yan duvarı
const STEP := 0.04         # m, yer ararken denenen aralık
const KEYS := Vector3(-2.72, 2.35, 0.40)
const REACH_EVERY := 2.6   # sn
const OWNER_AT := Vector3(1.0, 0.0, 1.9)
const HA_HA := Vector3(-0.42, 1.62, 0.0)           # sahibin başının yanı
const LAUGHS: Array[float] = [2.75, 4.25, 5.75]   # sn, sahibin kahkahaları
const BOLT := 2.85         # sn, ilk kahkahada pencerede şimşek çakar; hava nasıl olursa olsun
const BOLT_AT := Vector3(30.0, 176.0, 0.6)      # `_strike`
const BOLT_FROM := Vector3(0.3, 3.1, -2.0)      # m, pencereden giren ışık; ekibin üstünden aşar, parmaklığın gölgesini sahibe düşürür
const BOLT_LIGHT := 9.0
const LEAVES := 7.4        # sn, sahip bu anda gider
const STROLL := 1.1        # m/sn
## Hücrenin önündeki nöbetçi: sahnesi, durumu ve sayısı.
const GUARDS: Dictionary[StringName, Array] = {
	&"cat_castle": ["cat_view", EventBus.CatState.SLEEPING, 1],
	&"goose_manor": ["goose_view", GooseView.State.ALERT, 2],
	&"portrait_house": ["ghost_view", GhostView.State.ROAMING, 1],
	&"pirate_fort": ["parrot_view", ParrotView.State.REPEATING, 1],
	&"ice_castle": ["penguin_view", PenguinView.State.FOLLOWING, 3],
	&"toy_castle": ["soldier_view", SoldierView.State.WATCHING, 1],
	&"alchemist_castle": ["mimic_view", MimicView.State.GIGGLING, 1],
	&"dragon_castle": ["cat_view", EventBus.CatState.SLEEPING, 1],
}

## Durumu görüntüsünce okunan gövde.
class Stand extends Node3D:
	var state := 0

var _crew: Array[Runner] = []
var _owner := Stand.new()
var _owner_view := OwnerView.new()
var _lights := CastleLights.new()
var _reach_in := SHOTS[2]
var _laughed := 0
var _struck := false
var _bolt := SpotLight3D.new()

func length() -> float:
	return SHOTS[-1]

func setup(_layout: LevelLayout, theme: CastleTheme, crew: Array[Actor]) -> void:
	air.use_theme(theme)
	# Ay arka pencereden girer, parmaklıkların gölgesini yere düşürür.
	air.moon.rotation_degrees = Vector3(-34.0, 168.0, 0.0)
	var room := Node3D.new()
	add_child(room)
	_build(room)
	CastlePaint.apply(room, theme)
	RoomWalls.apply_plain(room, RoomWalls.Coat.DAMP, theme)
	RoomFloors.apply_plain(room, RoomWalls.Coat.DAMP, theme)
	_scribble(theme)
	add_child(_lights)
	_lights.use_theme(theme)
	_lights.alarm = 0.35
	_lights.add_lamp(&"fill", Transform3D(Basis.IDENTITY, Vector3(-0.3, 2.3, 2.2)))
	for spot: Transform3D in [Transform3D(Basis.IDENTITY, Vector3(-3.45, LevelLayout.TORCH_HEIGHT, 0.30)), Transform3D(Basis.IDENTITY, Vector3(3.0, LevelLayout.TORCH_HEIGHT, 0.30)), Transform3D(Basis(Vector3.UP, PI), Vector3(-1.9, LevelLayout.TORCH_HEIGHT, DEEP - 0.30))]:
		_put(room, &"props/torch_mounted", spot.origin, rad_to_deg(spot.basis.get_euler().y))
		_lights.add_lamp(&"torch", spot.translated_local(Vector3(0.0, 0.5, 0.35)))
	PieceLooks.light(room, theme)
	_put(room, &"props/keyring_hanging", KEYS + Vector3.UP * 0.35)
	_line_up(crew)
	add_child(_owner)
	_owner.state = EventBus.OwnerState.RETURNING
	_owner.position = OWNER_AT
	_owner.look_at_from_position(OWNER_AT, Vector3(0.6, 0.0, 0.0))
	_owner_view.castle = theme.id
	_owner.add_child(_owner_view)
	_post_guard(theme)
	_bolt.light_color = CastleAir.FLASH_LIGHT
	_bolt.light_specular = 0.0
	_bolt.spot_range = 12.0
	_bolt.spot_angle = 40.0
	_bolt.spot_attenuation = 0.6
	_bolt.shadow_enabled = true
	add_child(_bolt)
	_bolt.look_at_from_position(BOLT_FROM, OWNER_AT + Vector3.UP * 1.3)
	_play(0.0)

# ---- Yer ----------------------------------------------------------------------------

func _build(room: Node3D) -> void:
	for x in range(-2, 3):
		for z in range(-1, 2):
			_put(room, &"structure/floor_tile_large", Vector3(x * 4.0, 0.0, z * 4.0 + 2.0))
			_put(room, &"structure/ceiling_wood_large", Vector3(x * 4.0, LevelLayout.CEILING, z * 4.0 + 2.0))
		if x != 0:
			_put(room, &"structure/wall", Vector3(x * 4.0, 0.0, 0.0))
		_put(room, &"structure/wall_archedwindow_gated" if x == 0 else &"structure/wall", Vector3(x * 4.0, 0.0, -4.0))
		_put(room, &"structure/wall_doorway" if x == 1 else &"structure/wall_arched", Vector3(x * 4.0, 0.0, DEEP), 180.0)
	for side: float in [-1.0, 1.0]:
		_put(room, &"structure/wall", Vector3(side * 2.0, 0.0, -2.0), 90.0)
	_put(room, &"structure/dungeon_cell_door", Vector3.ZERO)
	_put(room, &"furniture/bed_floor", Vector3(-1.1, 0.0, -2.5))
	_put(room, &"props/cloth_bucket", Vector3(1.4, 0.0, -3.2))
	room.add_child(CastlePaint.roof(room))

static func _put(room: Node3D, model: StringName, at: Vector3, yaw := 0.0) -> Node3D:
	var piece := LevelKit.create(model)
	piece.position = at + Vector3.UP * (LevelLayout.FLOOR_TOP if at.y == 0.0 and not String(model).begins_with("structure/") else 0.0)
	piece.rotation_degrees.y = yaw
	room.add_child(piece)
	return piece

## Hücrenin duvarlarında tebeşir karalamaları.
func _scribble(theme: CastleTheme) -> void:
	var first := absi(hash(theme.id))
	for i in 4:
		var side := 1.0 if i % 2 else -1.0
		var wall := Transform3D(Basis(Vector3.UP, -PI / 2.0 * side), Vector3(side * 2.0, 0.0, -2.0))
		add_child(CellDoodles.mark(wall * CellDoodles.on_wall(0.8 * (1.0 if i < 2 else -1.0), 0.1), CellDoodles.DRAWINGS[(first + i) % CellDoodles.DRAWINGS.size()], CellDoodles.CHALKS[i % CellDoodles.CHALKS.size()]))

func _post_guard(theme: CastleTheme) -> void:
	if not GUARDS.has(theme.id):
		return
	var guard: Array = GUARDS[theme.id]
	for i: int in guard[2]:
		var stand := Stand.new()
		stand.state = guard[1]
		stand.position = Vector3(-1.7 + i * 0.75, LevelLayout.FLOOR_TOP, 1.25 + i * 0.35)
		stand.rotation.y = 0.35 - i * 0.3
		if theme.id == &"pirate_fort":
			_put(self, &"furniture/barrel_small", Vector3(stand.position.x, 0.0, stand.position.z))
			stand.position.y += 0.81
			stand.rotation.y = PI + 0.5
		add_child(stand)
		var view := (load("res://animation/%s.tscn" % guard[0]) as PackedScene).instantiate()
		stand.add_child(view)
		if view is MimicView:
			HidingLooks.disguise(view, theme)
		if theme.id == &"portrait_house":
			GhostGlow.attach(stand)

# ---- Ekip ---------------------------------------------------------------------------

## Uzundan kısaya, soldan sağa.
func _line_up(crew: Array[Actor]) -> void:
	var order: Array[Actor] = []
	for actor in crew:
		order.append(Actor.make(actor.slot, actor.hat, minf(actor.tall, TALLEST)))
	order.sort_custom(func(a: Actor, b: Actor) -> bool: return a.tall > b.tall)
	var wide := 0.0
	for actor in order:
		wide += _width(actor)
	var squeeze := minf(ROW / wide, 1.0)
	var x := -wide * squeeze / 2.0
	var row := PackedFloat32Array()
	for actor in order:
		row.append(x + _width(actor) * squeeze / 2.0)
		x += _width(actor) * squeeze
	var places := _clear_places(order, row)
	for i in order.size():
		var tall := order[i].tall
		var runner := Runner.new(order[i])
		# İki büklüm duranın başı öne uzanır; parmaklıktan dışarı çıkmasın.
		var bent := _bent(tall)
		runner.position = Vector3(places[i], LevelLayout.FLOOR_TOP, STANDING_AT - bent * 3.0 - (0.30 if squeeze < 0.85 and i % 2 else 0.0))
		runner.rotation.y = PI
		add_child(runner)
		# Yatay demir gözüne denk gelen dizlerini büker, altından bakar.
		var over := _face_height(tall, bent) + EYES - (RAIL if absf(places[i]) < DOOR_HALF else SIDE_RAIL)
		runner.view.crouch = bent + ((over + PEEK) / tall if absf(over) < PEEK else 0.0)
		runner.view.clips.hold(&"jailed")
		_crew.append(runner)

## Sıradakilerin yeri (m): `row` düz sıradır. Gözü demirin ya da kilidin arkasında kalan yana kayar ki filmde herkes kendini
## görsün; sıradaki yerine en yakın boşlukta durur, yanındakinin içine girmez.
static func _clear_places(order: Array[Actor], row: PackedFloat32Array) -> PackedFloat32Array:
	var spots := roundi(WALL_AT * 2.0 / STEP) + 1
	var costs: Array[PackedFloat32Array] = []   # kişi, yer → sıranın oraya kadarki en az kusuru
	var before: Array[PackedInt32Array] = []    # kişi, yer → o sırada soldakinin yeri
	for i in order.size():
		var tall := order[i].tall
		var face := _face_height(tall, _bent(tall))
		var edge := WALL_AT - 0.27 * BodyStretch.girth(tall)
		var apart := 0.7 * (row[i] - row[i - 1]) if i > 0 else 0.0
		costs.append(PackedFloat32Array())
		before.append(PackedInt32Array())
		for k in spots:
			var x := k * STEP - WALL_AT
			var least := 0.0 if i == 0 else INF
			var from := 0
			for j in k if i > 0 else 0:
				var sum := costs[i - 1][j] + maxf(apart - (k - j) * STEP, 0.0) * 4.0
				if sum < least:
					least = sum
					from = j
			costs[i].append(least + (x - row[i]) ** 2 + maxf(absf(x) - edge, 0.0) * 9.0 + (1.0 if _is_hidden(Vector2(x, face)) else 0.0))
			before[i].append(from)
	var places := row.duplicate()
	var at := 0
	for k in spots:
		at = k if costs and costs[-1][k] < costs[-1][at] else at
	for i in range(order.size() - 1, -1, -1):
		places[i] = at * STEP - WALL_AT
		at = before[i][at]
	return places

static func _is_hidden(face: Vector2) -> bool:
	return LOCK.has_point(face) or POSTS.any(func(post: Vector2) -> bool: return face.x > post.x and face.x < post.y)

## Tavana sığmayanın eğilme payı (0-1).
static func _bent(tall: float) -> float:
	return maxf(1.0 - HEADROOM / tall, 0.0)

static func _width(actor: Actor) -> float:
	return 0.16 + 0.64 * BodyStretch.girth(actor.tall)

## Yüzünün yeri.
func _face(runner: Runner) -> Vector3:
	return Vector3(runner.position.x, _face_height(runner.view.tall, runner.view.crouch), runner.position.z)

static func _face_height(tall: float, crouch: float) -> float:
	return LevelLayout.FLOOR_TOP + tall * (1.0 - crouch) * 0.95 - BodyStretch.head_height(tall) * 0.55

# ---- Oyun ---------------------------------------------------------------------------

func _step(delta: float) -> void:
	if _clock < LEAVES:
		return
	# Güldü, yoruldu; kapıya yürür.
	var way := Vector3(4.0, 0.0, DEEP + 1.5) - _owner.position
	if way.length() < 0.3:
		_owner.hide()
		return
	var goal := atan2(-way.x, -way.z)
	_owner.rotation.y = rotate_toward(_owner.rotation.y, goal, delta * 3.0)
	if absf(angle_difference(_owner.rotation.y, goal)) < 0.5:
		_owner.position += way.normalized() * STROLL * delta

func _play(delta: float) -> void:
	if _laughed < LAUGHS.size() and time > LAUGHS[_laughed]:
		_laughed += 1
		_owner_view.clips.play(&"laugh")
		MoodSign.laugh(_owner, HA_HA, HA_HA.y)
		cue.emit(&"laugh")
	if not _struck and time > BOLT:
		_struck = true
		_strike(BOLT_AT)
	_bolt.light_energy = air.flash * BOLT_LIGHT
	_bolt.visible = air.flash > 0.0
	var eyes := _owner_view.global_transform * _owner_view.rig.head_top(0.2)
	_film()
	var inside := time >= SHOTS[1] and time < SHOTS[2]
	for runner in _crew:
		# Hücrenin içinden bakan kameranın dibindeki, önünü kapatmasın.
		runner.visible = not inside or absf(runner.position.x - camera.position.x) > CLEAR
		if time < SHOTS[1]:
			runner.view.target = camera.global_position
		else:
			runner.view.target = eyes if _owner.visible else Vector3.INF
	_reach_in -= delta
	if _crew and _reach_in <= 0.0:
		_reach_in = REACH_EVERY
		_crew[0].view.reach_to(KEYS)

func _film() -> void:
	camera.fov = 50.0
	if time < SHOTS[1] and _crew:
		# Uzundan kısaya, yüzlerin önünden kayar.
		var t := smoothstep(0.35, SHOTS[1] - 0.35, time) * (_crew.size() - 1)
		var i := clampi(int(t), 0, maxi(_crew.size() - 2, 0))
		var at := _face(_crew[i]).lerp(_face(_crew[mini(i + 1, _crew.size() - 1)]), smoothstep(0.0, 1.0, t - i))
		var back := 1.75 - time * 0.12
		camera.position = at + Vector3(0.25, -0.05, back + maxf(at.y - 1.6, 0.0) * 0.25)
		camera.look_at(at)
	elif time < SHOTS[2]:
		var t := maxf(time - SHOTS[1], 0.0)
		camera.position = Vector3(1.36, 1.74, -0.95 + t * 0.06)
		camera.look_at(OWNER_AT + Vector3(0.05, 1.56, 0.0))
		camera.fov = 40.0
	else:
		var t := time - SHOTS[2]
		camera.position = Vector3(0.1 + sin(t * 0.17) * 0.5, 1.65, 5.3 - 0.5 * smoothstep(0.0, 6.0, t))
		camera.look_at(Vector3(-0.2, 1.7, 0.0))
		camera.fov = 46.0
