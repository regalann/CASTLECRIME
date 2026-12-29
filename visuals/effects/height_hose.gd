class_name HeightHose
extends MeshInstance3D
## Boy veren ile alan arasındaki hortum. `stop()` deyince alana doğru toplanıp silinir.

const CHEST := 0.62  # gövde boyunun oranı
## Kendi gözünden bakanın ucu karnından çıkar: göğsünden çıksaydı çömelince gözünün tam önünden başlardı.
const OWN_BELLY := 0.42
const TUBE := 0.035  # m, normal boyda hortumun yarıçapı
const RING := 0.48   # m, normal boyda ok halkasının yarıçapı
## Kendi gövdesinin okları bundan yakındır (m); gözünün önünden dev oklar geçmesin diye soluk görünür.
const OWN_ARROWS := 1.6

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
	var from := _end(giver)
	var to := _end(receiver)
	global_position = from.lerp(to, 0.5)
	_material.set_shader_parameter(&"from_point", from)
	_material.set_shader_parameter(&"to_point", to)
	_material.set_shader_parameter(&"middle_point", _middle(from, to))
	_sparks_down.global_position = giver.global_position + Vector3.UP * 0.1
	_sparks_up.global_position = receiver.global_position + Vector3.UP * 0.1
	_material.set_shader_parameter(&"radius", TUBE * ring_scale(maxf(_height(giver), _height(receiver))))
	_fit(_sparks_down, _height(giver), 0.85)
	_fit(_sparks_up, _height(receiver), 0.2)

## Hortum kemer gibi kalkar. Kendi gözünden bakanınki düz çıkıp arkadaşına kıvrılır; kalksaydı uzun bir arkadaşa
## giderken gözünün önünden geçerdi.
func _middle(from: Vector3, to: Vector3) -> Vector3:
	var middle := from.lerp(to, 0.5)
	if _is_mine(giver):
		middle.y = from.y
	elif _is_mine(receiver):
		middle.y = to.y
	else:
		middle.y += 0.22 + from.distance_to(to) * 0.16
	return middle

func _is_mine(body: Node3D) -> bool:
	var camera := get_viewport().get_camera_3d()
	return camera != null and body.is_ancestor_of(camera)

## Ok halkası gövdeyi sarar: cücede dar ve alçak, devde geniş ve yüksek.
func _fit(sparks: GPUParticles3D, height: float, along: float) -> void:
	var m: ParticleProcessMaterial = sparks.process_material
	var scale_by := ring_scale(height)
	m.emission_ring_radius = RING * scale_by
	m.emission_ring_inner_radius = RING * 0.88 * scale_by
	m.emission_shape_offset = Vector3.UP * height * along
	m.emission_ring_height = height * 0.3

static func ring_scale(height: float) -> float:
	return clampf(height / Tuning.HEIGHT_BASE, 0.5, 2.6)

func _end(body: Node3D) -> Vector3:
	if _is_mine(body):
		return body.global_position + Vector3.UP * _height(body) * OWN_BELLY
	var view := WorldEffects.view_of(body)
	if view and view.rig:  # kısa arkadaşına eğilenin göğsü de alçalır
		return view.global_transform * view.rig.at[HumanRig.CHEST]
	return body.global_position + Vector3.UP * _height(body) * CHEST

func _height(body: Node3D) -> float:
	return body.get(&"body_height") if &"body_height" in body else Tuning.HEIGHT_BASE

## Alanın çevresinde yukarı, verenin çevresinde aşağı akan oklar.
func _sparks(color: Color, direction: float) -> GPUParticles3D:
	var p := Particles.make(14, 0.6, Particles.arrow_mesh(direction), color)
	p.material_override = Particles.ink(color, OWN_ARROWS)
	# Halkanın ölçüsü her hortumda değişir, bu yüzden kopyası kullanılır.
	p.process_material = Particles.keep([&"hose", direction], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
		m.emission_ring_axis = Vector3.UP
		m.gravity = Vector3.ZERO
		m.direction = Vector3.UP * direction
		m.spread = 0.0
		m.initial_velocity_min = 1.6
		m.initial_velocity_max = 2.4
		return m).duplicate()
	p.top_level = true
	add_child(p)
	return p
