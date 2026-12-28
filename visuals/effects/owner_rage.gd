class_name OwnerRage
extends Node3D
## Her sersemleyişten daha hızlı kalkan şato sahibinin öfkesi: kulaklarından buhar tüter, her seferinde çoğalır,
## son basamakta başı alev alır. Uyuyunca geçer. Başın altına eklenir, onunla gezer.

const STEPS := CreatureTuning.OWNER_TEMPER_MAX
const EAR := Vector3(0.19, 0.20, 0.0)
const STEAM := Color(1.0, 1.0, 1.0, 0.42)
const HISS := 0.35             # sn, bir tıslama
const EVERY := Vector2(1.5, 0.55)   # sn, ilk ve son basamakta iki tıslama arası
## Başın çevresindeki alev dilleri: x yeri, y boyu (m).
const TONGUES: Array[Vector2] = [Vector2(0.03, 1.20), Vector2(-0.27, 0.82), Vector2(0.29, 0.92)]
const FIRE := Color("ff7a2a")

var step := 0
var _rest := 0.0      # sn, ayağa kalkmasına kalan
var _clock := 0.0
var _ears: Array[GPUParticles3D] = []
var _fire := Node3D.new()
var _light := OmniLight3D.new()

## Başın öfkesi; yoksa kurulur.
static func of(head: Node3D) -> OwnerRage:
	for child in head.get_children():
		if child is OwnerRage:
			return child
	var rage := OwnerRage.new()
	head.add_child(rage)
	return rage

func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		_ears.append(_steam(side))
	var quad := QuadMesh.new()
	quad.size = Vector2(1.25, 1.0)
	quad.center_offset = Vector3(0, 0.5, 0)
	for tongue in TONGUES:
		var flame := MeshInstance3D.new()
		flame.mesh = quad
		flame.material_override = Particles.keep([&"rage flame"], func() -> Resource:
			var m := ShaderMaterial.new()
			m.shader = preload("../lights/flame.gdshader")
			m.set_shader_parameter(&"tint", FIRE)
			m.set_shader_parameter(&"brightness", 1.5)
			m.set_shader_parameter(&"alarm", 1.0)
			return m)
		flame.set_instance_shader_parameter(&"phase", tongue.x * 30.0)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.position = Vector3(tongue.x, 0.10, -0.06)
		flame.scale = Vector3.ONE * tongue.y
		_fire.add_child(flame)
	add_child(_fire)
	_light.light_color = FIRE
	_light.omni_range = 4.5
	_light.position = Vector3(0, 0.6, 0.2)
	add_child(_light)
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void:
		if state == EventBus.OwnerState.SLEEPING:
			step = 0)
	_process(0.0)

## Bir basamak daha öfkelenir; `rest` saniye sonra ayağa kalkınca belli olur.
func grow(rest: float) -> void:
	step = mini(step + 1, STEPS)
	_rest = rest

func is_hissing() -> bool:
	return step > 0 and _rest <= 0.0 and fmod(_clock, lerpf(EVERY.x, EVERY.y, _part())) < HISS

func is_burning() -> bool:
	return step == STEPS and _rest <= 0.0

func _process(delta: float) -> void:
	_rest = maxf(_rest - delta, 0.0)
	_clock += delta
	for ear in _ears:
		ear.emitting = is_hissing()
		ear.amount_ratio = lerpf(0.4, 1.0, _part())
		ear.speed_scale = lerpf(0.9, 1.5, _part())
	var size := move_toward(_fire.scale.x, 1.0 if is_burning() else 0.01, delta * 2.5)
	_fire.scale = Vector3.ONE * size
	_fire.visible = size > 0.01
	_light.visible = _fire.visible
	_light.light_energy = size * randf_range(1.1, 1.5)

func _part() -> float:
	return float(step) / STEPS

func _steam(side: float) -> GPUParticles3D:
	var p := Particles.smoke(22, 0.7, 0.42, STEAM, 0.6)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(side, 0.45, -0.1)
	m.spread = 9.0
	m.initial_velocity_min = 1.3
	m.initial_velocity_max = 2.2
	m.damping_min = 2.0
	m.damping_max = 3.0
	m.gravity = Vector3(0, 0.8, 0)
	p.position = EAR * Vector3(side, 1, 1)
	p.emitting = false
	add_child(p)
	return p
