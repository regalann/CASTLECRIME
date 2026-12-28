class_name Strides
extends RefCounted
## Canlıların adımını izler; canlıyı yazanın ses için bir şey yapması gerekmez.
## Görüntüsü `foot_down` bildiriyorsa ayağın yere değdiği an, bildirmiyorsa yürüdüğü yol esas alınır.

const JUMP := 1.0             # m, tek karede bundan büyük yer değişimi ışınlanmadır
const STANDING := 0.05        # m, iki basış arasında bundan az yol yürüyüş değil, yerinde kıpırdanmadır
const MIN_GAP := 6            # fizik karesi; cücenin ayakları saniyede on beş kez basar, ses tıpırtı olarak kalsın
const FEET := 2               # dört ayaklının yalnızca ön ayakları duyulur

# Düğüm kimliği -> son adımdan beri yürüdüğü yol, son yeri.
var _walked: Dictionary[int, float] = {}
var _last: Dictionary[int, Vector3] = {}
# Düğüm kimliği -> görüntüsünün kimliği, son sorudan beri ayağı yere değdi mi.
var _feet: Dictionary[int, int] = {}
var _landed: Dictionary[int, bool] = {}
var _quiet: Dictionary[int, int] = {}   # düğüm kimliği -> son adımdan beri geçen kare

func clear() -> void:
	_walked.clear()
	_last.clear()
	_landed.clear()
	_quiet.clear()

## Düğüm son adımından beri bir adım attı mı? Her fizik karesinde bir kez sorulur.
func stepped(node: Node3D, stride: float) -> bool:
	var id := node.get_instance_id()
	var moved: Vector3 = node.global_position - _last.get(id, node.global_position)
	_last[id] = node.global_position
	moved.y = 0.0
	_quiet[id] = _quiet.get(id, MIN_GAP) + 1
	if moved.length() > JUMP:
		_landed.erase(id)
		return false
	_walked[id] = _walked.get(id, 0.0) + moved.length()
	if has_feet(node):
		# Aralık dolmadan gelen basış beklemez, sessiz geçer: geç çalan ses ayakla tutmaz.
		if not _landed.erase(id) or _quiet[id] < MIN_GAP or _walked[id] < STANDING:
			return false
	elif _walked[id] < stride:
		return false
	_walked[id] = 0.0
	_quiet[id] = 0
	return true

## Düğümün, ayağının yere değdiğini bildiren bir görüntüsü var mı? İlk soruşta ona bağlanır.
func has_feet(node: Node3D) -> bool:
	var id := node.get_instance_id()
	if is_instance_id_valid(_feet.get(id, 0)):
		return true
	for child in node.get_children():
		if child.has_signal(&"foot_down"):
			_feet[id] = child.get_instance_id()
			child.connect(&"foot_down", _on_foot_down.bind(id))
			return true
	return false

func _on_foot_down(foot: int, _at: Vector3, id: int) -> void:
	if foot < FEET:
		_landed[id] = true
