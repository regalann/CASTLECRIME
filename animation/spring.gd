class_name Spring
extends RefCounted
## Hedefine yaylanarak giden değer. Uzayan gövdenin sallanması ve inişteki çökme bundan gelir.

var value := Vector3.ZERO
var velocity := Vector3.ZERO
## Saniyedeki salınım ve sönme (1: hiç taşmaz).
var frequency := 3.0
var damping := 0.5

func _init(hertz := 3.0, damp := 0.5) -> void:
	frequency = hertz
	damping = damp

func update(delta: float, target := Vector3.ZERO) -> Vector3:
	# Kapalı (implicit) çözüm: kare hızı düşse de patlamaz.
	var w := TAU * frequency
	var pull := w * w * delta
	velocity = (velocity + (target - value) * pull) / (1.0 + 2.0 * damping * w * delta + pull * delta)
	value += velocity * delta
	return value

func kick(impulse: Vector3) -> void:
	velocity += impulse

func reset(to := Vector3.ZERO) -> void:
	value = to
	velocity = Vector3.ZERO
