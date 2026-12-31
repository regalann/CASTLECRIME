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
const HEADROOM := 3.35     # m, bundan uzunu iki büklümdür
const CLEAR := 0.75        # m
const TALLEST := 4.4       # m, hücreye bundan uzunu sığmaz; dev bu boyda gösterilir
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
		stand.add_child((load("res://animation/%s.tscn" % guard[0]) as PackedScene).instantiate())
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
	for i in order.size():
		var actor := order[i]
		var runner := Runner.new(actor)
		# İki büklüm duranın başı öne uzanır; parmaklıktan dışarı çıkmasın.
		var bent := maxf(1.0 - HEADROOM / actor.tall, 0.0)
		runner.position = Vector3(x + _width(actor) * squeeze / 2.0, LevelLayout.FLOOR_TOP, STANDING_AT - bent * 3.0 - (0.30 if squeeze < 0.85 and i % 2 else 0.0))
		runner.rotation.y = PI
		x += _width(actor) * squeeze
		add_child(runner)
		runner.view.crouch = bent
		runner.view.clips.hold(&"jailed")
		_crew.append(runner)

static func _width(actor: Actor) -> float:
	return 0.16 + 0.64 * BodyStretch.girth(actor.tall)

## Yüzünün yeri.
func _face(runner: Runner) -> Vector3:
	var shown := minf(runner.view.tall, HEADROOM)
	return runner.position + Vector3(0.0, shown * 0.95 - BodyStretch.head_height(runner.view.tall) * 0.55, 0.0)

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
