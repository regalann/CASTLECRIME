class_name NetItemBody
extends Node
## Eşya gövdesinin (RigidBody3D) çocuğu olur ve yerini her makinede aynı tutar.
## item_id sahneye girmeden önce verilir ve aynı eşya için her makinede aynıdır.

@export var item_id := 0
## Elde taşınırken her makinede kapatılır: eşya artık taşıyanın gövdesini izler.
@export var synced := true:
	set(value):
		if value == synced:
			return
		synced = value
		if is_inside_tree():
			_register(value)

var _body: RigidBody3D

func _ready() -> void:
	EventBus.session_started.connect(_freeze_on_client)
	_freeze_on_client()

func _enter_tree() -> void:
	_body = get_parent() as RigidBody3D
	if synced:
		_register(true)

func _exit_tree() -> void:
	if synced:
		_register(false)

func _register(on: bool) -> void:
	if on:
		Net.items.add_body(item_id, _body)
	else:
		Net.items.remove_body(item_id)

func _freeze_on_client() -> void:
	if not Net.is_host():
		_body.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		_body.freeze = true
