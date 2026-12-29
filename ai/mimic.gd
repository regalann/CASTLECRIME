class_name Mimic
extends ObstacleCreature
## Sandığa benzeyen canavar. Yanında konuşulunca kıkırdar; dokunanı ısırıp tutar. Tutulanı arkadaşı çekip kurtarır
## (interact/, player_released), yoksa kendisi bırakır. Yanına düşen eşyayı ısırınca da ağzı açık, zararsız kalır.

enum State { HIDDEN, GIGGLING, BITING, OPENED }

const TAG := &"mimic"
const VIEW := "res://animation/mimic_view.tscn"
const MODEL := "res://assets/characters/mimic.glb"

var victim := 0

var _left := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	_show(VIEW, MODEL)
	EventBus.player_released.connect(_on_player_gone)
	EventBus.player_left.connect(_on_player_gone)
	EventBus.player_caught.connect(func(id: int) -> void:
		if id == victim and world.is_deciding():
			let_go())

func on_noise(at: Vector3, _heard: float, kind: EventBus.NoiseKind, _peer_id: int) -> void:
	if state not in [State.HIDDEN, State.GIGGLING]:
		return
	var gap := global_position.distance_to(at)
	if kind == EventBus.NoiseKind.VOICE and gap <= CreatureTuning.MIMIC_GIGGLE_RANGE:
		_left = CreatureTuning.MIMIC_GIGGLE_TIME
		_set_state(State.GIGGLING)
	elif kind == EventBus.NoiseKind.ITEM and gap <= CreatureTuning.MIMIC_ITEM_RANGE:
		_snap()

func think(delta: float) -> void:
	_left -= delta
	match state:
		State.HIDDEN, State.GIGGLING:
			if state == State.GIGGLING and _left <= 0.0:
				_set_state(State.HIDDEN)
			_bite_who_touches()
		State.BITING:
			if _left <= 0.0:
				let_go()
		State.OPENED:
			if _left <= 0.0:
				_set_state(State.HIDDEN)

func _bite_who_touches() -> void:
	for body in world.thieves.loose():
		if flat_distance(body.global_position) <= CreatureTuning.MIMIC_BITE_RANGE and absf(body.global_position.y - global_position.y) < 1.0:
			victim = body.peer_id
			_left = CastleTuning.MIMIC_HOLD_TIME
			_set_state(State.BITING)
			EventBus.noise_made.emit(global_position, CastleTuning.MIMIC_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
			EventBus.player_grabbed.emit(victim, obstacle_id)
			return

## Eşyayı ısırdı: ses çıkarır ama kimseyi tutmaz.
func _snap() -> void:
	_left = CreatureTuning.MIMIC_OPEN_TIME
	_set_state(State.OPENED)
	EventBus.noise_made.emit(global_position, CastleTuning.MIMIC_NOISE, EventBus.NoiseKind.OBSTACLE, 0)

## Tuttuğunu bırakır. Nedeni ne olursa olsun duyurulmalıdır: oyuncunun gövdesi ancak player_released ile çözülür.
func let_go() -> void:
	if state == State.BITING:
		# Sinyal alanın kendisini taşır: _on_player_gone onu sıfırlayınca sonraki dinleyenlere 0 giderdi.
		var freed := victim
		EventBus.player_released.emit(freed)

func _on_player_gone(peer_id: int) -> void:
	if state == State.BITING and peer_id == victim and world.is_deciding():
		victim = 0
		_left = CreatureTuning.MIMIC_OPEN_TIME
		_set_state(State.OPENED)
