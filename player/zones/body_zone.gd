class_name BodyZone
extends Area3D
## İçindeki oyuncunun hareketini veya adım sesini değiştiren alan. Başlangıç noktası tabanın ortasıdır.
## Her makinede aynı yere konur. Oyuncuyu kendisi bulur, etkisini PlayerBody her karede sorar.

## Genişlik (x), yükseklik (y), derinlik (z).
@export var size := Vector3(2.0, 1.0, 2.0):
	set(value):
		size = value
		_box.size = value
		_collision.position.y = value.y * 0.5

var _box := BoxShape3D.new()
var _collision := CollisionShape3D.new()

func _init() -> void:
	collision_layer = 0
	collision_mask = BodyTuning.LAYER_PLAYER
	_collision.shape = _box
	add_child(_collision)
	size = size
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

## Oyuncunun ayak ortası alanın üstünde mi? Kenarına değen gövde içeride sayılmaz.
func covers(body: PlayerBody) -> bool:
	var at := to_local(body.global_position)
	return absf(at.x) <= size.x * 0.5 and absf(at.z) <= size.z * 0.5

func _on_body_entered(node: Node3D) -> void:
	if node is PlayerBody:
		(node as PlayerBody).zones.append(self)

func _on_body_exited(node: Node3D) -> void:
	if node is PlayerBody:
		(node as PlayerBody).zones.erase(self)
