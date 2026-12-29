class_name Runner
extends Node3D
## Son sahnede koşan bir hırsızın gövdesi. Görüntüsü (`VanRider`) altındadır ve yalnızca bunun yer değişimini izler.

## Kamyonete göre yeri (m).
var way := Vector3.ZERO
var view := VanRider.new()

func _init(actor: FinaleStage.Actor) -> void:
	view.slot = actor.slot
	view.tall = actor.tall
	add_child(view)

func is_grounded() -> bool:
	return position.y < 0.12
