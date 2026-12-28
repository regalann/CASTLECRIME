class_name LootBody
extends RigidBody3D
## Düşen, itilen, çarpınca ses çıkaran eşya gövdesi. Yalnızca host'ta serbesttir;
## istemcilerde ağ katmanı `freeze = true` yapıp konumu yazar.
## Değer, kırılma ve envanter `interact/` işidir; kırılma için `impacted` dinlenir.

signal impacted(speed: float)

var _last_velocity := Vector3.ZERO
var _cooldown := 0.0

func _ready() -> void:
	collision_layer = BodyTuning.LAYER_ITEM
	collision_mask = BodyTuning.LAYER_WORLD | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
	contact_monitor = true
	max_contacts_reported = 4
	continuous_cd = true

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_cooldown = maxf(_cooldown - state.step, 0.0)
	var change := (state.linear_velocity - _last_velocity).length()
	_last_velocity = state.linear_velocity
	if state.get_contact_count() == 0 or _cooldown > 0.0 or change < BodyTuning.IMPACT_MIN_SPEED:
		return
	_cooldown = BodyTuning.IMPACT_COOLDOWN
	impacted.emit(change)
	EventBus.noise_made.emit(global_position, MovementRules.impact_loudness(mass, change),
			EventBus.NoiseKind.ITEM, 0)

## Eşyayı bırakır veya fırlatır. Verilen hız çarpma sayılmaz.
func release(at: Vector3, initial_velocity := Vector3.ZERO) -> void:
	global_position = at
	freeze = false
	linear_velocity = initial_velocity
	_last_velocity = initial_velocity
