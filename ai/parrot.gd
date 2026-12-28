class_name Parrot
extends ObstacleCreature
## Kafesteki papağan. Yakınında konuşulanı ezberler, biraz sonra bağırarak tekrarlar. Fısıltıyı duymaz.
## Örtü susturur, bisküvi oyalar. Sözü VoiceEcho çalar; gürültüyü bu yayar.

enum State { IDLE, LISTENING, REPEATING, EATING, COVERED }

const TAG := &"parrot"
const VIEW := "res://animation/parrot_view.tscn"
const MODEL := "res://assets/characters/parrot.glb"
const CAGE := "res://assets/obstacles/parrot_cage.glb"
const BISCUIT := &"biscuit"

var echo := VoiceEcho.new()

var _left := 0.0
var _bait := 0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	global_position = Vector3(global_position.x, p_world.level.global_position.y + marker.floor_y, global_position.z) \
			- global_basis.z * CreatureTuning.PARROT_CAGE_GAP
	var cage: Node3D = (load(CAGE) as PackedScene).instantiate()
	cage.rotation.y = PI
	add_child(cage)
	_show(VIEW, MODEL)
	view.position.y = CreatureTuning.PARROT_PERCH
	echo.name = "Echo"
	echo.position.y = CreatureTuning.PARROT_PERCH
	add_child(echo)

func on_switch(on: bool, _switch_id: int) -> void:
	echo.cancel()
	_set_state(State.COVERED if on else State.IDLE)

func on_noise(_position: Vector3, heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if state == State.IDLE and kind == EventBus.NoiseKind.VOICE and heard > CastleTuning.PARROT_HEARS:
		echo.hear(peer_id, CastleTuning.PARROT_DELAY)
		_left = CastleTuning.PARROT_DELAY
		_set_state(State.LISTENING)

func think(delta: float) -> void:
	_left -= delta
	if state in [State.IDLE, State.LISTENING]:
		_look_for_biscuit()
	match state:
		State.LISTENING:
			if _left <= 0.0:
				_left = CreatureTuning.PARROT_REPEAT_TIME
				_set_state(State.REPEATING)
				EventBus.noise_made.emit(echo.global_position, CastleTuning.PARROT_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
		State.REPEATING:
			if _left <= 0.0 and echo.state != VoiceEcho.State.TALKING:
				_set_state(State.IDLE)
		State.EATING:
			if not world.baits.has(_bait):
				_set_state(State.IDLE)
			elif _left <= 0.0:
				world.finish_bait(_bait)
				_set_state(State.IDLE)

func _look_for_biscuit() -> void:
	for id in world.baits:
		if world.baits[id].kind == BISCUIT and global_position.distance_to(world.baits[id].position) <= CreatureTuning.PARROT_SMELL_RANGE:
			_bait = id
			_left = CreatureTuning.PARROT_EAT_TIME
			echo.cancel()
			_set_state(State.EATING)
			return
