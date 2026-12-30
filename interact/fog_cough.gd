class_name FogCough
extends Node3D
## Yer sisi: başı sisin altında kalan 3 saniyede bir öksürür. Yanında ıslak bez taşıyan öksürmez.
## Sisi göstermek visuals/ işidir.

const RAG := &"wet_rag"
const RAG_OFF := 0.6   # sn, sisten çıkanın bezi bu kadar sonra iner; sisin kıyısında inip kalkmasın

var hub: Interaction
var marker: LevelMarker
var castle: Node3D
var _breath: Dictionary[int, float] = {}
var _rag_left: Dictionary[int, float] = {}

func is_clear() -> bool:
	for id: LevelMarker in get_tree().get_nodes_in_group(&"level_switch"):
		if id.settings.get("hazard", -1) == marker.id:
			var vent := hub.thing(StringName("switch:%d" % id.id))
			if vent and vent.state == HighSwitch.ON:
				return true
	return false

## Islak bez şu an yüzünde mi? Her makinede bilinir.
func wears_rag(peer_id: int) -> bool:
	return peer_id in _rag_left

## Islak bezi yoksa bu siste öksürür mü?
func in_fog(body: PlayerBody) -> bool:
	var head := castle.to_local(body.global_position + Vector3.UP * body.body_height)
	var feet := castle.to_local(body.global_position + Vector3.UP * 0.1)
	return marker.zone.has_point(feet) and head.y < marker.zone.end.y and not hub.hiding.is_hidden(body.peer_id)

func _physics_process(delta: float) -> void:
	if not hub.is_open:
		_rag_left.clear()
		return
	var clear := is_clear()
	for body in hub.bodies():
		var rag := hub.items.carried(body.peer_id, RAG)
		var inside := not clear and in_fog(body)
		_wear(body.peer_id, rag != null, inside, delta)
		if not hub.is_host():
			continue
		if rag or not inside:
			_breath.erase(body.peer_id)
			if rag and inside:
				hub.items.spend(rag)
			continue
		_breath[body.peer_id] = _breath.get(body.peer_id, 0.0) + delta
		if _breath[body.peer_id] >= CastleTuning.COUGH_PERIOD:
			_breath[body.peer_id] = 0.0
			EventBus.noise_made.emit(body.global_position, CastleTuning.COUGH_NOISE, EventBus.NoiseKind.OBSTACLE, body.peer_id)

func _wear(peer_id: int, has_rag: bool, inside: bool, delta: float) -> void:
	var left: float = RAG_OFF if inside else _rag_left.get(peer_id, 0.0) - delta
	if has_rag and left > 0.0:
		_rag_left[peer_id] = left
	else:
		_rag_left.erase(peer_id)
