class_name BodyTestCase
extends TestCase
## Gövde testlerinin ortak sahnesi ve yardımcıları.

const SPEEDUP := 20

var world: Node3D
var noises: Array[Dictionary] = []

func before_each() -> void:
	# Oyun saati hızlanır, bir fizik adımı yine 1/60 saniye kalır.
	Engine.time_scale = SPEEDUP
	Engine.physics_ticks_per_second = 60 * SPEEDUP
	Engine.max_physics_steps_per_frame = 8 * SPEEDUP
	EventBus.noise_made.connect(_on_noise)

func after_each() -> void:
	EventBus.noise_made.disconnect(_on_noise)
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8

func _on_noise(pos: Vector3, loudness: float, kind: EventBus.NoiseKind, id: int) -> void:
	noises.append({"pos": pos, "loudness": loudness, "kind": kind, "id": id})

func verify(what: String, ok: bool, detail: Variant = "") -> void:
	check("%s %s" % [what, detail], ok)

func fresh() -> void:
	if world:
		world.free()
	world = Node3D.new()
	add_child(world)
	box(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	noises.clear()

func box(center: Vector3, size: Vector3, tilt := 0.0) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = size
	body.add_child(shape)
	body.position = center
	body.rotation.x = tilt
	world.add_child(body)
	return body

func spawn(height: float, at := Vector3.ZERO, id := 1) -> PlayerBody:
	var p := preload("res://player/player.tscn").instantiate()
	p.peer_id = id
	p.position = at
	p.height = height
	p._shown_height = height
	p.body_height = height
	world.add_child(p)
	return p

func flat_speed(p: PlayerBody) -> float:
	return Vector2(p.velocity.x, p.velocity.z).length()

func step_sum() -> float:
	return noises.reduce(func(a: float, n: Dictionary) -> float: return a + n.loudness, 0.0)

func loot(mass: float, at: Vector3) -> LootBody:
	var item: LootBody = LootBody.new()
	item.mass = mass
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * 0.3
	item.add_child(shape)
	item.position = at
	world.add_child(item)
	return item
