class_name UiSounds
extends Node
## Bütün düğmelere tık ve üzerine gelme sesi ekler; menüyü yazanın bir şey yapması gerekmez.
## Başka ses isteyen düğmeye `sound` meta'sı yazılır: "ui/confirm", "ui/back". Boş yazılırsa ses çıkmaz.

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	for button: BaseButton in get_tree().root.find_children("*", "BaseButton", true, false):
		_on_node_added(button)

func _on_node_added(node: Node) -> void:
	var button := node as BaseButton
	if button == null or button.pressed.is_connected(_on_pressed):
		return
	button.pressed.connect(_on_pressed.bind(button))
	button.mouse_entered.connect(_on_hovered.bind(button))

func _on_pressed(button: BaseButton) -> void:
	var cue := StringName(button.get_meta(&"sound", &"ui/click"))
	if cue:
		_sfx.play_flat(cue)

func _on_hovered(button: BaseButton) -> void:
	if not button.disabled and button.get_meta(&"sound", &"ui/click"):
		_sfx.play_flat(&"ui/hover")
