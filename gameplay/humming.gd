class_name Humming
extends Node
## Mırıldananın gürültüsü. Oyun sahnesine bir tane konur, yalnızca host'ta çalışır.
## Normal konuşma kadar duyulur; ince ya da kalın sesle açılan engeller bunu konuşmadan ayırmaz.

var _humming: Dictionary[int, bool] = {}
var _left := 0.0

func _ready() -> void:
	EventBus.humming_changed.connect(_on_humming_changed)
	EventBus.player_left.connect(func(id: int) -> void: _humming.erase(id))

func _on_humming_changed(peer_id: int, on: bool) -> void:
	if on:
		_humming[peer_id] = true
	else:
		_humming.erase(peer_id)

func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0 or not multiplayer.is_server():
		return
	_left = VoiceChat.NOISE_INTERVAL
	for body: PlayerBody in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
		if _humming.has(body.peer_id):
			EventBus.noise_made.emit(body.global_position, Tuning.VOICE_NORMAL, EventBus.NoiseKind.VOICE, body.peer_id)
