class_name Strides
extends RefCounted
## Canlıların adımını hareketlerinden çıkarır; canlıyı yazanın ses için bir şey yapması gerekmez.

const JUMP := 1.0             # m, tek karede bundan büyük yer değişimi ışınlanmadır

# Düğüm kimliği -> son adımdan beri yürüdüğü yol, son yeri.
var _walked: Dictionary[int, float] = {}
var _last: Dictionary[int, Vector3] = {}

func clear() -> void:
	_walked.clear()
	_last.clear()

## Düğüm son adımından beri bir adım boyu yürüdü mü? Her fizik karesinde bir kez sorulur.
func stepped(node: Node3D, stride: float) -> bool:
	var id := node.get_instance_id()
	var moved: Vector3 = node.global_position - _last.get(id, node.global_position)
	_last[id] = node.global_position
	moved.y = 0.0
	if moved.length() > JUMP:
		return false
	_walked[id] = _walked.get(id, 0.0) + moved.length()
	if _walked[id] < stride:
		return false
	_walked[id] = 0.0
	return true
