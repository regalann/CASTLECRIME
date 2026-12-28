class_name HeightHose
extends MeshInstance3D
## Boy veren ile alan arasındaki hortum. `stop()` deyince alana doğru toplanıp silinir.

const CHEST := 0.62  # gövde boyunun oranı

var giver: Node3D
var receiver: Node3D
var _material: ShaderMaterial
var _reach := 0.0
var _stopping := false
var _sparks_up: GPUParticles3D
var _sparks_down: GPUParticles3D

static func between(from: Node3D, to: Node3D) -> HeightHose:
	var hose := HeightHose.new()
	hose.giver = from
	hose.receiver = to
	return hose

func _ready() -> void:
	var tube := CylinderMesh.new()
	tube.radial_segments = 10
	tube.rings = 40
	tube.cap_top = false
	tube.cap_bottom = false
	tube.height = 1.0
	mesh = tube
	_material = ShaderMaterial.new()
	_material.shader = preload("height_hose.gdshader")
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Tepe noktaları shader'da dünyaya yerleşir; sınır kutusu iki ucu da kapsamalı.
	extra_cull_margin = 8.0
	top_level = true
	_sparks_up = _sparks(Color("ffd23f"), 1.0)
	_sparks_down = _sparks(Color("40d9f2"), -1.0)
	_follow()

func stop() -> void:
	_stopping = true
	_sparks_up.emitting = false
	_sparks_down.emitting = false

func _process(delta: float) -> void:
	_reach = move_toward(_reach, 0.0 if _stopping else 1.0, delta * 6.0)
	if not is_instance_valid(giver) or not is_instance_valid(receiver) or not giver.is_inside_tree() or not receiver.is_inside_tree():
		_stopping = true
		giver = null
		receiver = null
	if _stopping and _reach <= 0.0:
		# Son kıvılcımlar sönsün.
		visible = _sparks_up.emitting
		get_tree().create_timer(0.7).timeout.connect(queue_free)
		set_process(false)
		return
	_material.set_shader_parameter(&"reach", _reach)
	_follow()

func _follow() -> void:
	if giver == null or receiver == null:
		return
	var from := _chest(giver)
	var to := _chest(receiver)
	global_position = from.lerp(to, 0.5)
	_material.set_shader_parameter(&"from_point", from)
	_material.set_shader_parameter(&"to_point", to)
	_sparks_down.global_position = giver.global_position + Vector3.UP * 0.1
	_sparks_up.global_position = receiver.global_position + Vector3.UP * 0.1

func _chest(body: Node3D) -> Vector3:
	var height: float = body.get(&"body_height") if &"body_height" in body else Tuning.HEIGHT_BASE
	return body.global_position + Vector3.UP * height * CHEST

## Alanın çevresinde yukarı, verenin çevresinde aşağı akan oklar.
func _sparks(color: Color, direction: float) -> GPUParticles3D:
	var p := Particles.make(14, 0.6, Particles.arrow_mesh(direction), color)
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 0.48
	m.emission_ring_inner_radius = 0.42
	m.emission_ring_height = 0.6
	m.emission_shape_offset = Vector3.UP * (0.4 if direction > 0.0 else 1.6)
	m.gravity = Vector3.ZERO
	m.direction = Vector3.UP * direction
	m.spread = 0.0
	m.initial_velocity_min = 1.6
	m.initial_velocity_max = 2.4
	p.top_level = true
	add_child(p)
	return p
