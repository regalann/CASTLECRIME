class_name CameraShake
extends Node
## Devin adımı, ejderhanın kükremesi, kafaya gelen eşya yakındaki oyuncunun ekranını sarsar. Kameranın yerine ve
## dönüşüne dokunmaz, görüntüyü birkaç santim kaydırır. Ayarlardan baş sallanmasını kapatanda çalışmaz.

const GROUP := &"camera_shake"
const CALM := 7.0         # /sn, sönme hızı
const MOST := 0.10        # m

var _strength := 0.0
var _time := 0.0
var _shaken: Camera3D

func _ready() -> void:
	add_to_group(GROUP)

## `strength`: kaymanın boyu (m), noktanın dibinde. `reach` metrede sıfıra iner.
func at(point: Vector3, strength: float, reach: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		kick(strength * pow(clampf(1.0 - camera.global_position.distance_to(point) / reach, 0.0, 1.0), 1.5))

func kick(strength: float) -> void:
	_strength = minf(maxf(_strength, strength * Controls.head_bob_scale), MOST)

func _process(delta: float) -> void:
	_time += delta
	_strength *= exp(-CALM * delta)
	var camera := get_viewport().get_camera_3d()
	if camera != _shaken and is_instance_valid(_shaken):
		_place(_shaken, Vector2.ZERO)
	_shaken = camera
	if camera:
		_place(camera, Vector2(sin(_time * 53.0), cos(_time * 41.0)) * _strength if _strength > 0.0005 else Vector2.ZERO)

func _place(camera: Camera3D, offset: Vector2) -> void:
	camera.h_offset = offset.x
	camera.v_offset = offset.y
