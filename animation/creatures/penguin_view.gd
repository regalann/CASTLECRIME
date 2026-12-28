class_name PenguinView
extends BirdView
## Penguenin görüntüsü: annesi sandığı en uzun oyuncunun peşinde paytak paytak yürür.

enum State { CALM, FOLLOWING, CONFUSED, EATING }

const MODEL := preload("res://assets/characters/penguin.glb")

func _build() -> void:
	waddle = 15.0
	look_limit = Vector2(55.0, 60.0)
	_set_bird(MODEL, Vector3(0.062, 0.150, 0.152), Vector3(0.038, 0.043, 0.029), Color("3a3a48"))

func honk() -> void:
	clips.play(&"penguin_honk")

func _state_clip() -> StringName:
	match state:
		State.FOLLOWING:
			return &"penguin_adore" if _still else &"penguin_follow"
		State.CONFUSED:
			return &"penguin_confused" if _still else &"penguin_follow"
		State.EATING:
			return &"penguin_eat" if _still else &"penguin_follow"
	return &"" if _still else &"penguin_follow"
