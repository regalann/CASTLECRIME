class_name FogCough
extends Node3D
## Yer sisi: başı sisin altında kalan 3 saniyede bir öksürür. Yanında ıslak bez taşıyan öksürmez.
## Sisi göstermek visuals/ işidir.

const RAG := &"wet_rag"

var hub: Interaction
var marker: LevelMarker
var castle: Node3D
var _breath: Dictionary[int, float] = {}

func is_clear() -> bool:
	for id: LevelMarker in get_tree().get_nodes_in_group(&"level_switch"):
		if id.settings.get("hazard", -1) == marker.id:
			var vent := hub.thing(StringName("switch:%d" % id.id))
			if vent and vent.state == HighSwitch.ON:
				return true
	return false

## Islak bezi yoksa bu siste öksürür mü?
func in_fog(body: PlayerBody) -> bool:
	var head := castle.to_local(body.global_position + Vector3.UP * body.body_height)
	var feet := castle.to_local(body.global_position + Vector3.UP * 0.1)
	return marker.zone.has_point(feet) and head.y < marker.zone.end.y and not hub.hiding.is_hidden(body.peer_id)

func _physics_process(delta: float) -> void:
	if not hub.is_host() or not hub.is_open:
		return
	var clear := is_clear()
	for body in hub.bodies():
		var rag := hub.items.carried(body.peer_id, RAG)
		if clear or rag or not in_fog(body):
			_breath.erase(body.peer_id)
			if rag and not clear and in_fog(body):
				hub.items.spend(rag)
			continue
		_breath[body.peer_id] = _breath.get(body.peer_id, 0.0) + delta
		if _breath[body.peer_id] >= CastleTuning.COUGH_PERIOD:
			_breath[body.peer_id] = 0.0
			EventBus.noise_made.emit(body.global_position, CastleTuning.COUGH_NOISE, EventBus.NoiseKind.OBSTACLE, body.peer_id)
