class_name ChaseDust
extends Node3D
## Kovalayan şato sahibinin ardında kalan toz; hızlandıkça koyulaşır. Sahibin altına eklenir, bir kez kurulur.

const SPEED := Vector2(3.0, 6.0)    # m/sn, tozun başladığı ve en çok olduğu hız
const HEELS := Vector3(0.0, 0.10, 0.25)   # m; sahibin önü -Z'dir
const FEEL := 8.0                   # /sn, ölçülen hızın yumuşaması

var speed := 0.0

var _smoke: GPUParticles3D
var _last := Vector3.INF

func _init(color := WorldEffects.DUST, amount := 18) -> void:
	_smoke = Particles.smoke(amount, 0.9, 0.62, color)

static func behind(castle_owner: Node3D, color := WorldEffects.DUST, amount := 18) -> void:
	if not castle_owner.has_node(^"ChaseDust"):
		var dust := ChaseDust.new(color, amount)
		dust.name = "ChaseDust"
		dust.position = HEELS
		castle_owner.add_child(dust)

func _ready() -> void:
	var m: ParticleProcessMaterial = _smoke.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.18
	m.spread = 70.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.7
	_smoke.emitting = false
	add_child(_smoke)

## İstemciye yalnızca sahibin yeri gelir; hızını her makine kendisi ölçer.
func _process(delta: float) -> void:
	var at := global_position
	if _last != Vector3.INF:
		speed = lerpf(speed, Vector2(at.x - _last.x, at.z - _last.z).length() / delta, 1.0 - exp(-FEEL * delta))
	_last = at
	_smoke.emitting = speed > SPEED.x and get_parent().get(&"state") == EventBus.OwnerState.CHASING
	_smoke.amount_ratio = clampf(remap(speed, SPEED.x, SPEED.y, 0.35, 1.0), 0.0, 1.0)

func is_blowing() -> bool:
	return _smoke.emitting
