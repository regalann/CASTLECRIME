class_name HeadLumps
extends Node3D
## Kafasına eşya yiyenin başında çıkan yara bantlı şişlikler; her vuruşta bir tane daha fırlar. Hırsızınkiler üst üste
## binip şapkasını kaldırır, bir dakikada iner. Şato sahibininkiler başının çevresine dizilir, uyuyunca iner: kaç kez
## sersemlediği, yani ne kadar hızlandığı uzaktan sayılır. Başın altına eklenir, onunla gezer ve büyür.

const KEEP := 60.0          # sn, son vuruştan sonra hırsızın şişi bu kadar durur
const SINK := 1.6           # sn, inmesi
const SPRING := Vector2(7.0, 19.0)   # /sn sönme, radyan/sn: fırlayıp yaylanma
const HATS := "res://assets/characters/hat_"
const SKIN := Color("d99a73")
const SORE := Color("ee5a4d")
const TAPE := Color("f4e2bd")
const PAD := Color("fffaf0")
## Üst üste binenler: yarıçapı ve boyu (m).
const TOWER: Array[Vector2] = [Vector2(0.155, 0.15), Vector2(0.125, 0.115), Vector2(0.095, 0.09)]
const TOWER_FOOT := 0.40    # m, ilkinin çıktığı yer
const BEND := 0.055         # radyan, başın her m/sn hızı için kulenin yatması
const BEND_MOST := 0.30
## Sahibin başının çevresindekiler: çıktığı yer ve baktığı yön.
const AROUND: Array[Array] = [
	[Vector3(0.15, 0.39, 0.16), Vector3(0.6, 0.9, 1.0)], [Vector3(-0.21, 0.35, 0.08), Vector3(-1.0, 0.7, 0.5)],
	[Vector3(0.05, 0.33, -0.21), Vector3(0.2, 0.7, -1.0)], [Vector3(-0.04, 0.43, 0.20), Vector3(-0.2, 1.0, 1.0)],
	[Vector3(0.24, 0.31, -0.04), Vector3(1.0, 0.5, -0.1)],
]
const AROUND_SIZE := Vector2(0.13, 0.145)

var _lumps: Array[MeshInstance3D] = []
var _ages: Array[float] = []
var _stacked := true
var _left := INF            # sn, inmeye başlamasına kalan
var _bend := Spring.new(1.9, 0.22)   # koşunca geride kalan, durunca sallanan kule
var _was := Vector3.INF

## `head` hırsızın veya şato sahibinin baş kemiğidir. En çoğuna varınca yenisi çıkmaz, süresi uzar.
static func grow_on(head: Node3D, stacked: bool) -> HeadLumps:
	var lumps: HeadLumps
	for child in head.get_children():
		if child is HeadLumps and not child.is_queued_for_deletion():
			lumps = child
	if lumps == null:
		lumps = HeadLumps.new()
		lumps._stacked = stacked
		head.add_child(lumps)
	lumps._grow()
	return lumps

func count() -> int:
	return _lumps.size()

func _ready() -> void:
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _left = -SINK)
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void:
		if not _stacked and state == EventBus.OwnerState.SLEEPING:
			_left = 0.0)

func _exit_tree() -> void:
	_seat_hat(Transform3D(Basis.IDENTITY, Vector3.UP * TOWER_FOOT), 0.0)

func _grow() -> void:
	_left = KEEP if _stacked else INF
	if _lumps.size() == (TOWER.size() if _stacked else AROUND.size()):
		_ages[-1] = 0.12
		return
	var lump := MeshInstance3D.new()
	lump.mesh = Particles.keep([&"lump"], _mesh)
	lump.material_override = Particles.keep([&"lump paint"], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.6
		return m)
	add_child(lump)
	_lumps.append(lump)
	_ages.append(0.0)

func _process(delta: float) -> void:
	_left -= delta
	if _left <= -SINK:
		queue_free()
		return
	var sunk := 1.0 - smoothstep(0.0, SINK, -_left)
	for i in _lumps.size():
		_ages[i] += delta
		_lumps[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _is_mine() else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if _stacked:
		_pile_up(delta, sunk)
	else:
		_spread(sunk)

func _spread(sunk: float) -> void:
	for i in _lumps.size():
		var up: Vector3 = AROUND[i][1].normalized()
		var side := up.cross(Vector3.BACK).normalized()
		_lumps[i].transform = Transform3D(Basis(side, up, side.cross(up)).scaled_local(_shape(i, AROUND_SIZE, sunk)), AROUND[i][0])

## Her şiş bir alttakinin tepesine, şapka da en üsttekine oturur; kule koşarken geriye yatar, durunca sallanır.
func _pile_up(delta: float, sunk: float) -> void:
	var moved := (global_position - _was) / delta if _was.is_finite() and delta > 0.0 else Vector3.ZERO
	_was = global_position
	var pull := (global_basis.orthonormalized().inverse() * moved * BEND).limit_length(BEND_MOST)
	var bend := _bend.update(delta, pull if moved.length() < 15.0 else Vector3.ZERO)
	var turn := Basis(Vector3(-bend.z, 0.0, bend.x).normalized(), Vector2(bend.x, bend.z).length()) if bend.length_squared() > 0.000001 else Basis.IDENTITY
	var top := Transform3D(Basis.IDENTITY, Vector3.UP * TOWER_FOOT)
	for i in _lumps.size():
		var shape := _shape(i, TOWER[i], sunk)
		top.basis *= turn
		_lumps[i].transform = (top * Transform3D(Basis(Vector3.UP, 0.5 * i - 0.3), Vector3.ZERO)).scaled_local(shape)
		top.origin += top.basis.y * shape.y * 1.25
	_seat_hat(top, sunk)

func _shape(i: int, size: Vector2, sunk: float) -> Vector3:
	return Vector3(size.x, size.y, size.x) * maxf(_swell(_ages[i]) * sunk, 0.01)

## Şapka en üsttekinin tepesine yan oturur; şiş yoksa kendi yerine döner.
func _seat_hat(top: Transform3D, tilt: float) -> void:
	for hat in get_parent().get_children():
		if hat is Node3D and hat.scene_file_path.begins_with(HATS):
			hat.transform = top.rotated_local(Vector3.BACK, 0.16 * tilt * (_lumps.size() % 2 * 2 - 1))
			hat.position.y += BodyStretch.HEAD - TOWER_FOOT

static func _swell(age: float) -> float:
	return 1.0 - exp(-SPRING.x * age) * cos(SPRING.y * age)

## Oyuncu kendi başının içinden bakar; şişinin yalnızca gölgesini görür.
func _is_mine() -> bool:
	var camera := get_viewport().get_camera_3d()
	var view: Node = self
	while view and not view is HumanView:
		view = view.get_parent()
	return camera != null and view != null and view.get_parent().is_ancestor_of(camera)

## 1 m yarıçaplı, altı kesik top; önünde (+Z) çapraz iki yara bandı.
static func _mesh() -> ArrayMesh:
	var pen := LowPoly.new()
	const RINGS := 6
	for i in RINGS:
		var arc := PackedVector2Array()
		for k in 2:
			var from_top := PI * 0.72 * (i + k) / RINGS
			arc.append(Vector2(0.0 if i + k == 0 else sin(from_top), cos(from_top)))
		pen.lathe(arc, 10, SORE.lerp(SKIN, clampf((i - 1.0) / (RINGS - 1.0), 0.0, 1.0)))
	var middle := Vector3(0.0, 0.72, 0.70).normalized()
	for turn: float in [PI * 0.25, PI * 0.75]:
		var along := Vector3.RIGHT.rotated(middle, turn).normalized()
		_tape(pen, middle, along, 0.62, 0.17, 1.04, TAPE)
	_tape(pen, middle, Vector3.RIGHT.rotated(middle, PI * 0.25), 0.18, 0.165, 1.07, PAD)
	return pen.commit()

static func _tape(pen: LowPoly, middle: Vector3, along: Vector3, reach: float, wide: float, out: float, color: Color) -> void:
	const PARTS := 4
	var across := middle.cross(along)
	for i in PARTS:
		var corners: Array[Vector3] = []
		for k in 2:
			var turn := lerpf(-reach, reach, float(i + k) / PARTS)
			for side: float in [-wide, wide]:
				corners.append((middle * cos(turn) + along * sin(turn) + across * side).normalized() * out)
		pen.triangle(corners[0], corners[1], corners[3], color)
		pen.triangle(corners[0], corners[3], corners[2], color)
