class_name Pranks
extends Node
## Arkadaşlar arası şakalar: attığı eşyayla sersemletmek, boş elle itmek. Host karar verir; sonucu her makinede
## player_stunned ve player_shoved anlatır, hareketi itilenin kendi gövdesi yapar (PlayerBody).
## Saklananın kapağını dışarıdan tutmak Hiding'dedir, sonu burada biter.

var hub: Interaction
var _clock := 0.0
var _safe_until: Dictionary[int, float] = {}  # yalnızca host: oyuncu bu ana kadar yeniden sersemlemez
var _rested_at: Dictionary[int, float] = {}   # yalnızca host: oyuncu bu andan önce yeniden itemez

func _ready() -> void:
	EventBus.player_stunned.connect(_on_stunned)
	EventBus.player_shoved.connect(func(peer_id: int, _by: int, _push: Vector3) -> void: _play(&"item/hit_soft", peer_id))

func _physics_process(delta: float) -> void:
	_clock += delta

## Boş elle itilebilecek arkadaş: baktığı, kolunun yettiği, arada duvar olmayan. İpucu ile host kararı aynı hesaptır.
func target_of(body: PlayerBody, look: Vector3, slack := 0.0) -> PlayerBody:
	var best: PlayerBody = null
	var best_miss := Tuning.TRANSFER_AIM_RADIUS + slack
	var eye := body.global_position + Vector3.UP * body.eye_height()
	for friend in hub.bodies():
		if friend == body or hub.hiding.is_hidden(friend.peer_id):
			continue
		var miss := TransferRules.aim_miss(eye, look, friend.global_position, friend.body_height)
		if miss <= best_miss and TransferRules.connected(body, friend, InteractTuning.SHOVE_ARM + slack):
			best = friend
			best_miss = miss
	return best

# --- Host ---

## Baktığı arkadaşı iter. Uzun olan uzağa savurur; dev, savurduğunu sersemletir de.
func shove(peer_id: int, look: Vector3, slack := 0.0) -> void:
	var body := hub.body_of(peer_id)
	if body == null or not look.is_finite() or look.is_zero_approx() or _clock < _rested_at.get(peer_id, 0.0):
		return
	var friend := target_of(body, look, slack)
	if friend == null:
		return
	_rested_at[peer_id] = _clock + InteractTuning.SHOVE_COOLDOWN
	var ahead := Vector3(look.x, 0.0, look.z).normalized()
	if ahead == Vector3.ZERO:
		ahead = InteractRules.forward(body)
	var ratio := body.height / friend.height
	fling(friend, peer_id, InteractRules.shove_velocity(ahead, ratio))
	if ratio >= InteractTuning.SHOVE_STUN_RATIO:
		stun(friend.peer_id, peer_id, InteractTuning.SHOVE_STUN_TIME)

func fling(friend: PlayerBody, by: int, push: Vector3) -> void:
	Net.movement.allow_push(friend.peer_id, BodyTuning.SHOVE_TOP, 0.0)
	EventBus.player_shoved.emit(friend.peer_id, by, push)
	EventBus.noise_made.emit(friend.global_position, InteractTuning.SHOVE_LOUDNESS * push.length() / InteractTuning.SHOVE_SPEED,
			EventBus.NoiseKind.ITEM, by)

func stun(peer_id: int, by: int, seconds: float) -> void:
	if _clock >= _safe_until.get(peer_id, 0.0) and hub.body_of(peer_id) and not hub.hiding.is_hidden(peer_id):
		EventBus.player_stunned.emit(peer_id, by if by != peer_id else 0, seconds)

# --- Her makinede ---

func _on_stunned(peer_id: int, _by: int, seconds: float) -> void:
	_play(&"owner/bonk", peer_id)
	if hub.is_host():
		_safe_until[peer_id] = _clock + seconds + InteractTuning.STUN_GUARD
		hub.items.drop_forced(peer_id)

func _play(cue: StringName, peer_id: int) -> void:
	var body := hub.body_of(peer_id)
	if body:
		hub.play(cue, body.global_position + Vector3.UP * body.eye_height())
