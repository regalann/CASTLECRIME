extends TestCase
## Tuş ve bakıştan boy aktarımına kadar bütün yol, gerçek girdi olaylarıyla.

const FakeBody := preload("res://gameplay/demo/fake_body.gd")
const Rig := preload("res://gameplay/player_rig.tscn")

var me: CharacterBody3D
var friend: CharacterBody3D
var rig: PlayerRig
var target := 0

func before_each() -> void:
	EventBus.height_target_changed.connect(_on_target)
	add_child(HeightTransfer.new())
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	me = FakeBody.new()
	add_child(me)
	friend = FakeBody.new()
	friend.peer_id = 2
	friend.position.z = -1.5
	add_child(friend)
	rig = Rig.instantiate()
	me.add_child(rig)
	await frames(5)

func after_each() -> void:
	for action in [Controls.GIVE_HEIGHT, Controls.MOVE_BACK]:
		press(action, false)
	await frames(2)

func _on_target(id: int) -> void:
	target = id

func press(action: StringName, down: bool) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = down
	Input.parse_input_event(e)

func test_hold_to_give() -> void:
	equal("önündeki arkadaş hedef", target, 2)
	press(Controls.GIVE_HEIGHT, true)
	await frames(60)
	check("basılı tutunca boy geçer", friend.height > 2.0)
	press(Controls.GIVE_HEIGHT, false)
	await frames(3)
	var h: float = friend.height
	await frames(10)
	equal("bırakınca durur", friend.height, h)

func test_looking_away_stops() -> void:
	press(Controls.GIVE_HEIGHT, true)
	await frames(5)
	rig._add_look(Vector2(PI / 2, 0))
	await frames(10)
	var h: float = friend.height
	check("aktarım başlamıştı", h > Tuning.HEIGHT_BASE)
	await frames(10)
	equal("başka yere dönünce durur", friend.height, h)
	equal("hedef kalmaz", target, 0)

func test_controls_disabled() -> void:
	press(Controls.MOVE_BACK, true)
	await frames(30)
	check("geri yürür", me.position.z > 0.5)
	rig.controls_enabled = false
	await frames(30)
	near("kontroller kapanınca durur", Vector2(me.velocity.x, me.velocity.z).length(), 0.0, 0.01)
	equal("kapalıyken hedef yok", target, 0)
