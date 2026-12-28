class_name ParrotView
extends BirdView
## Papağanın görüntüsü. Başlangıç noktası ayaklarının altıdır; position ile tüneğe konur, yürümez.

enum State { IDLE, LISTENING, REPEATING, EATING, COVERED }

const MODEL := preload("res://assets/characters/parrot.glb")
const CLIPS := {
	State.IDLE: &"parrot_idle", State.LISTENING: &"parrot_listen", State.REPEATING: &"parrot_repeat",
	State.EATING: &"parrot_eat", State.COVERED: &"parrot_sleep",
}

func _build() -> void:
	_perched = true
	look_limit = Vector2(40.0, 75.0)
	_set_bird(MODEL, Vector3(0.052, 0.098, 0.092), Vector3(0.030, 0.033, 0.025), Color("b8242e"))

func _pose_body(delta: float) -> void:
	# Kafes yerinden oynarsa ayakları tünekle birlikte gider.
	stepper.reset(motion.root)
	super(delta)

func _state_clip() -> StringName:
	return CLIPS.get(state, &"")
