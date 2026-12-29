class_name MoodSign
extends Node3D
## Bir canlının başının üstündeki işaret: uyku, şüphe, öfke, korku, keyif, kahkaha.
## Canlının altına eklenir; `mood` değişince işaret zıplayarak değişir.

enum Mood { NONE, SLEEP, CURIOUS, ANGRY, SCARED, HAPPY, LAUGH }

const COLORS: Dictionary[Mood, Color] = {
	Mood.SLEEP: Color("b9d4ff"), Mood.CURIOUS: Color("ffd84a"), Mood.ANGRY: Color("ff4b3a"),
	Mood.SCARED: Color("7fe0ff"), Mood.HAPPY: Color("ff7fa8"), Mood.LAUGH: Color("ffe14a"),
}
const LAUGH_TIME := 1.1   # sn, bir "HA"nın ömrü; dördü bu sürede art arda çıkar

@export var mood := Mood.NONE:
	set(value):
		if value == mood:
			return
		mood = value
		if is_node_ready():
			_show()

## İşaretin boyu (m).
@export var size := 0.35

var _symbol: MeshInstance3D
var _stream: GPUParticles3D
var _bounce := 0.0
var _covers := 0
static var _letters: Dictionary[String, TextMesh] = {}

## `tall` boyundaki birinin başından, `who` düğümüne göre `at` noktasından bir kez "HA HA" yükselir; kendini siler.
static func laugh(who: Node3D, at: Vector3, tall: float) -> void:
	var mark := MoodSign.new()
	mark.name = "Laugh"
	mark.mood = Mood.LAUGH
	mark.size = clampf(tall * 0.15, 0.16, 0.7)
	mark.position = at
	who.add_child(mark)
	who.get_tree().create_timer(LAUGH_TIME * 2.0).timeout.connect(mark.queue_free)

func _ready() -> void:
	_symbol = MeshInstance3D.new()
	_symbol.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_symbol)
	_show()

## `cover` durdukça görünmez: başının önündeki bir şeyle üst üste binmesin.
func yield_to(cover: Node) -> void:
	if cover.tree_exiting.is_connected(_uncover):
		return
	_covers += 1
	hide()
	cover.tree_exiting.connect(_uncover)

func _uncover() -> void:
	_covers -= 1
	visible = _covers == 0

func _show() -> void:
	# Eski işaret beklemeden kalkar; uyanan kedinin üstünde Z kalmasın.
	if _stream:
		_stream.queue_free()
		_stream = null
	_symbol.visible = mood in [Mood.CURIOUS, Mood.ANGRY]
	match mood:
		Mood.CURIOUS: _symbol.mesh = _letter("?")
		Mood.ANGRY: _symbol.mesh = _letter("!")
		Mood.SLEEP: _stream = _rising(_letter("Z"), 3, 2.6, 0.32)
		Mood.HAPPY: _stream = _rising(Particles.heart_mesh(size * 0.32), 4, 1.6, 0.5)
		Mood.SCARED: _stream = _drops()
		Mood.LAUGH:
			_stream = _rising(_letter("HA"), 4, LAUGH_TIME, 1.3, 30.0)
			_stream.one_shot = true
	if _symbol.visible:
		_symbol.material_override = _outlined(COLORS[mood])
		_symbol.scale = Vector3.ONE * size
		_bounce = 1.0
	set_process(_symbol.visible)

func _process(delta: float) -> void:
	_bounce = move_toward(_bounce, 0.0, delta * 2.0)
	_symbol.scale = Vector3.ONE * size * (1.0 + sin(_bounce * PI * 3.0) * _bounce * 0.5)
	_symbol.position.y = size * 0.5 + absf(sin(Time.get_ticks_msec() / 1000.0 * (9.0 if mood == Mood.ANGRY else 4.0))) * size * 0.18
	var camera := get_viewport().get_camera_3d()
	if camera:
		var to := camera.global_position - global_position
		_symbol.global_rotation = Vector3(0.0, atan2(to.x, to.z), 0.0)

func _rising(mesh: Mesh, amount: int, lifetime: float, speed: float, spread := 12.0) -> GPUParticles3D:
	var p := Particles.make(amount, lifetime, mesh, COLORS[mood])
	p.process_material = Particles.keep([&"rising", mesh, size], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.direction = Vector3(0.35, 1.0, 0.0)
		m.spread = spread
		m.initial_velocity_min = speed * 0.8
		m.initial_velocity_max = speed
		m.gravity = Vector3.ZERO
		m.scale_min = 0.6 if mesh is TextMesh else 0.8
		m.scale_max = 1.0
		if mesh is TextMesh:
			m.scale_min *= size
			m.scale_max *= size
		m.angle_min = -18.0
		m.angle_max = 18.0
		return m)
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	add_child(p)
	return p

func _drops() -> GPUParticles3D:
	var p := Particles.make(8, 0.55, Particles.puff_mesh(size * 0.10), COLORS[mood])
	p.process_material = Particles.keep([&"drops"], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.direction = Vector3.UP
		m.spread = 60.0
		m.initial_velocity_min = 1.2
		m.initial_velocity_max = 1.8
		m.gravity = Vector3.DOWN * 7.0
		return m)
	add_child(p)
	return p

## Her zeminde okunsun diye koyu kenarlı.
static func _outlined(color: Color) -> StandardMaterial3D:
	return Particles.keep([&"outlined", color], func() -> Resource:
		var paint: StandardMaterial3D = Particles.glow(color).duplicate()
		var edge := StandardMaterial3D.new()
		edge.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		edge.albedo_color = Color("1a1428")
		edge.cull_mode = BaseMaterial3D.CULL_FRONT
		edge.grow = true
		edge.grow_amount = 0.07
		paint.next_pass = edge
		return paint)

## 1 m boyunda, kalınlığı olan harf.
static func _letter(text: String) -> TextMesh:
	if not _letters.has(text):
		var mesh := TextMesh.new()
		mesh.text = text
		mesh.font_size = 64
		mesh.pixel_size = 1.0 / 46.0
		mesh.depth = 0.22
		_letters[text] = mesh
	return _letters[text]
