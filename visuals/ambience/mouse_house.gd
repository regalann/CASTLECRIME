class_name MouseHouse
extends Node3D
## Duvarın dibindeki süpürgeliğe oyulmuş minik fare evi; her şatoda bir tane. Kısacık hırsıza kapıya çıkıp el sallar;
## irisi veya uyanık bir kedi yaklaşınca içeri kaçar, kapısını çarpar, ışığını söndürür. Çarpışması ve sesi yoktur.

const WALLS: Array[StringName] = [&"wall", &"wall_cracked"]
const SKIRTING := 0.5          # m, süpürgeliğin yüzünün duvarın ortasından uzaklığı
const FRONT := Rect2(-0.75, 0.0, 1.35, 1.5)   # önünde boş kalması gereken yer: x, odaya doğru
const FROM_DOOR := 1.6         # m
const YARD := 1.3              # m, bu kadar yakınına başka bir şey dökülmez
const SMALL := 0.95            # m, bundan kısa hırsızdan korkmaz
const FRIEND_NEAR := 3.0       # m
const GIANT_NEAR := 1.75        # m, iri birinden boyunun her metresi için bu kadar uzakta kaçar; çömelen yaklaşabilir
const CAT_NEAR := 5.0
const CALM := 3.0              # sn, korkutan gittikten sonra kapının yeniden açılması
const INSIDE := -0.09          # m, farenin kapıya göre yeri: içeride, eşikten bakarken, dışarıda
const PEEK := 0.004
const OUTSIDE := 0.13

var _door := MeshInstance3D.new()
var _glow := MeshInstance3D.new()
var _mouse := MeshInstance3D.new()
var _arm := MeshInstance3D.new()
var _lamp := OmniLight3D.new()
var _smoke: GPUParticles3D
var _open := 1.0
var _at := PEEK
var _scared := 0.0
var _clock := 0.0
var _friend: Node3D

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spot := place(layout, theme.id)
	visible = spot != Transform3D()
	set_process(visible)
	if not visible:
		return
	var home := Node3D.new()
	home.transform = spot
	add_child(home)
	var paint: StandardMaterial3D = Particles.keep([&"mouse paint"], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.85
		return m)
	var house := MeshInstance3D.new()
	house.mesh = MouseHouseMesh.house(theme.petals)
	_door.mesh = MouseHouseMesh.door(theme.cloth.lightened(0.1))
	_door.position = Vector3(-MouseHouseMesh.DOOR.x, 0.0, 0.012)
	_mouse.mesh = MouseHouseMesh.mouse()
	_arm.mesh = MouseHouseMesh.arm()
	_arm.position = Vector3(0.026, 0.066, 0.006)
	_mouse.add_child(_arm)
	_glow.mesh = MouseHouseMesh.glow()
	for part: MeshInstance3D in [house, _door, _mouse, _arm, _glow]:
		part.material_override = paint if part != _glow else Particles.ink(Color(1.15, 1.15, 1.15), 0.05)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.visibility_range_end = 22.0
		if part != _arm:
			home.add_child(part)
	_lamp.light_color = MouseHouseMesh.WARM
	_lamp.omni_range = 1.5
	_lamp.light_energy = 0.32
	_lamp.position = MouseHouseMesh.LAMP + Vector3(0, 0.02, 0.10)
	_lamp.distance_fade_enabled = true
	_lamp.distance_fade_begin = 14.0
	home.add_child(_lamp)
	_smoke = Particles.smoke(7, 2.6, 0.13, Color(0.86, 0.86, 0.92, 0.5), 0.35)
	var m: ParticleProcessMaterial = _smoke.process_material
	m.spread = 6.0
	m.initial_velocity_min = 0.10
	m.initial_velocity_max = 0.16
	m.gravity = Vector3(0.02, 0.01, 0.02)
	_smoke.position = MouseHouseMesh.CHIMNEY
	_smoke.visibility_range_end = 14.0
	home.add_child(_smoke)

## Evin yeri; +Z odaya bakar, başlangıcı süpürgeliğin dibidir. Uygun duvar yoksa boş Transform3D.
static func place(layout: LevelLayout, castle: StringName) -> Transform3D:
	var best := Transform3D()
	var least := INF
	var taken: Dictionary[LevelLayout.Room, Array] = {}
	for face in CastleWalls.faces(layout):
		var room := face.front
		if face.model not in WALLS or CastleWalls.is_outdoors(room) or room.dead_end or room.id == &"treasury" or face.key.x != room.level:
			continue
		var at := face.at * Transform3D(Basis.IDENTITY, Vector3(0, LevelLayout.FLOOR_TOP, SKIRTING))
		if layout.points.any(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.HAZARD and (p.room == room.id or p.zone.grow(0.5).has_point(at.origin))):
			continue
		var front := at * AABB(Vector3(FRONT.position.x, 0, FRONT.position.y), Vector3(FRONT.size.x, 0.1, FRONT.size.y))
		var flat := Rect2(front.position.x, front.position.z, front.size.x, front.size.z)
		if not taken.has(room):
			taken[room] = FloorRugs.taken(layout, room)
		if not FloorRugs.is_floor(layout, room, flat) or taken[room].any(flat.intersects):
			continue
		if layout.openings.any(func(o: LevelLayout.Opening) -> bool: return o.pos.distance_to(at.origin) < FROM_DOOR):
			continue
		var luck := float(absi(hash([castle, face.key, face.at.basis.z.round()])) % 1000)
		if luck < least:
			least = luck
			best = at
	return best

func is_hiding() -> bool:
	return _scared > 0.0

func is_greeting() -> bool:
	return _friend != null and not is_hiding()

func _process(delta: float) -> void:
	_clock += delta
	_scared = maxf(_scared - delta, 0.0)
	_friend = null
	var near := FRIEND_NEAR
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		var gap := who.global_position.distance_to(_door.global_position)
		var tall: float = who.get(&"height") if &"height" in who else Tuning.HEIGHT_BASE
		if tall >= SMALL and gap < GIANT_NEAR * (who.get(&"body_height") if &"body_height" in who else tall):
			_scared = CALM
		elif tall < SMALL and gap < near:
			near = gap
			_friend = who
	for cat: Node3D in get_tree().get_nodes_in_group(&"cats"):
		if cat.get(&"state") != EventBus.CatState.SLEEPING and cat.global_position.distance_to(_door.global_position) < CAT_NEAR:
			_scared = CALM
	var goal := INSIDE if is_hiding() else OUTSIDE if _friend else PEEK
	# Önce içeri girer, sonra kapı çarpar; önce kapı açılır, sonra çıkar.
	if is_hiding():
		_at = move_toward(_at, goal, delta * 0.8)
		if _at < INSIDE * 0.5:
			_open = move_toward(_open, 0.0, delta * 7.0)
	else:
		_open = move_toward(_open, 1.0, delta * 2.0)
		if _open > 0.6:
			_at = move_toward(_at, goal, delta * 0.16)
	_door.rotation.y = -deg_to_rad(118.0) * _open
	_glow.visible = _open > 0.05
	_lamp.visible = _glow.visible
	_smoke.emitting = _glow.visible
	var walking := absf(_at - goal) > 0.001
	var hop := absf(sin(_clock * 13.0)) * 0.010 if walking or is_greeting() else 0.0
	_mouse.position = Vector3(0, 0.013 + hop, _at)
	_mouse.rotation = Vector3(0, 0, sin(_clock * 13.0) * 0.12 if walking else 0.0)
	if is_greeting() and not walking:
		var to: Vector3 = _mouse.get_parent_node_3d().to_local(_friend.global_position) - _mouse.position
		_mouse.rotation.y = clampf(atan2(to.x, to.z), -1.2, 1.2)
	_arm.rotation = Vector3(0, 0, -0.45 + sin(_clock * 15.0) * 0.5) if is_greeting() else Vector3(0.5, 0, -2.4)
