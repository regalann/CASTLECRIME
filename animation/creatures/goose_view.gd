class_name GooseView
extends BirdView
## Kazın görüntüsü. captain sahneye eklenmeden önce yazılırsa miğferli lider gelir.

enum State { CALM, ALERT, CHASING, FLEEING, EATING, PENNED }

const MODEL := preload("res://assets/characters/goose.glb")
const CAPTAIN := preload("res://assets/characters/goose_captain.glb")

@export var captain := false

func _build() -> void:
	_run_speed = 2.2
	_set_bird(CAPTAIN if captain else MODEL, Vector3(0.052, 0.098, 0.082), Vector3(0.037, 0.042, 0.031), Color("e8a23c"))

func honk() -> void:
	clips.play(&"goose_honk")

func peck() -> void:
	clips.play(&"goose_peck")

func _state_clip() -> StringName:
	match state:
		State.CALM, State.PENNED:
			return &"goose_graze" if _still else &""
		State.ALERT:
			return &"goose_alert"
		State.CHASING:
			return &"goose_threaten" if _still else &"goose_chase"
		State.FLEEING:
			return &"goose_flee"
		State.EATING:
			return &"goose_eat" if _still else &""
	return &""
