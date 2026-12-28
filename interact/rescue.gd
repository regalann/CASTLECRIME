class_name Rescue
extends Interactable
## Bir engelin (taklit sandık) tuttuğu arkadaşı çekip kurtarmak. Tutma kararı ve kendiliğinden bırakma ai/ işidir.

var _grabbed: Dictionary[int, bool] = {}

func _ready() -> void:
	everywhere = true
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void: _grabbed[id] = true)
	EventBus.player_released.connect(func(id: int) -> void: _grabbed.erase(id))
	EventBus.player_left.connect(func(id: int) -> void: _grabbed.erase(id))

func _nearest(body: PlayerBody, slack: float) -> PlayerBody:
	if _grabbed.has(body.peer_id):
		return null
	var best: PlayerBody = null
	var least := InteractTuning.RESCUE_ARM + slack
	for id in _grabbed:
		var friend := hub.body_of(id)
		if friend and friend.global_position.distance_to(body.global_position) < least:
			least = friend.global_position.distance_to(body.global_position)
			best = friend
	return best

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var friend := _nearest(body, slack)
	if friend == null:
		return null
	var o := InteractOffer.new(InteractOffer.PULL_FREE, &"FRIEND")
	o.hold_time = CastleTuning.MIMIC_PULL_TIME_TALL if body.height >= CastleTuning.TALL - 0.001 else CastleTuning.MIMIC_PULL_TIME
	return o.aimed(friend.global_position + Vector3.UP * friend.body_height * 0.6, InteractTuning.AIM_DOOR)

func perform(peer_id: int) -> void:
	var friend := _nearest(hub.body_of(peer_id), InteractTuning.HOST_SLACK)
	if friend:
		EventBus.player_released.emit(friend.peer_id)
