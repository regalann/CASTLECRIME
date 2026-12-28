class_name Door
extends Interactable
## Açılıp kapanan kapı. Kapalıyken oyuncuyu, eşyayı ve görüşü keser. Kedi ve sahip katman 8'e çarpmaz,
## yaklaşınca kapı onlara kendiliğinden açılır. Kanat noktanın +Z tarafına açılır; seviye orayı boş tutar.

enum { CLOSED, OPEN }

const THICKNESS := 0.12

var opening := Vector2(1.6, 3.0)
var opens_for_creatures := true
## Yanlışsa yalnızca bir kol açıp kapatır.
var by_hand := true

var _body := StaticBody3D.new()
var _shape := CollisionShape3D.new()
var _hinges: Array[Node3D] = []

func setup(size: Vector2) -> void:
	opening = size
	_shape.shape = BoxShape3D.new()
	_shape.shape.size = Vector3(size.x, size.y, THICKNESS)
	_shape.position.y = size.y * 0.5
	_body.collision_layer = BodyTuning.LAYER_DOOR
	_body.collision_mask = 0
	_body.add_child(_shape)
	add_child(_body)
	var leaves := _leaf_count()
	var width := size.x / leaves
	for i in leaves:
		var hinge := Node3D.new()
		var side := 1.0 if i == 0 else -1.0
		hinge.position.x = -size.x * 0.5 * side
		hinge.set_meta(&"side", side)
		hinge.add_child(_make_leaf(width, size.y, side))
		add_child(hinge)
		_hinges.append(hinge)

func _leaf_count() -> int:
	return 2 if opening.x > 2.2 else 1

## Şu an içinden geçilir mi?
func is_passable() -> bool:
	return state == OPEN

## Kanadın menteşesi x = 0'dadır, `side` yönüne uzanır.
func _make_leaf(width: float, height: float, side: float) -> Node3D:
	return leaf_from("res://assets/structure/wall_doorway.glb", "wall_doorway_door", width, height, side)

static func leaf_from(path: String, part: String, width: float, height: float, side: float) -> Node3D:
	var leaf := MeshInstance3D.new()
	var scene := (load(path) as PackedScene).instantiate()
	leaf.mesh = (scene.find_child(part, true, false) as MeshInstance3D).mesh
	scene.free()
	var box := leaf.mesh.get_aabb()
	var flat := Vector3(width / box.size.x, height / box.size.y, minf(1.0, THICKNESS * 2.0 / box.size.z))
	leaf.scale = Vector3(flat.x * side, flat.y, flat.z * side)
	leaf.position = Vector3(-box.position.x * flat.x * side, -box.position.y * flat.y, 0.0)
	return leaf

## Her makinede şato kurulurken çağrılır.
func start_open() -> void:
	state = OPEN
	first_state = OPEN
	on_state_changed(true)

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if not by_hand:
		return null
	var local := to_local(body.global_position)
	if absf(local.y) > 1.0 or Vector2(maxf(absf(local.x) - opening.x * 0.25, 0.0), local.z).length() > InteractTuning.DOOR_ARM + slack:
		return null
	var o := InteractOffer.new(InteractOffer.CLOSE if state == OPEN else InteractOffer.OPEN, &"DOOR")
	# Açık kanat yana yaslıdır; hem kanada hem boşluğa bakmak yeter.
	o.aimed(to_global(Vector3(0.0, 1.2, 0.0)), InteractTuning.AIM_DOOR if state == CLOSED else opening.x * 0.7)
	if state == OPEN and hub.is_host() and is_doorway_busy():
		return o.block(InteractOffer.DOORWAY)
	return o

func perform(_peer_id: int) -> void:
	hub.set_state(key, CLOSED if state == OPEN else OPEN)

func on_state_changed(sudden: bool) -> void:
	_shape.set_deferred(&"disabled", is_passable())
	if sudden:
		for hinge in _hinges:
			hinge.rotation.y = _target_angle(hinge)
	else:
		hub.play(_cue(), global_position)

func _cue() -> StringName:
	return &"door/open" if state == OPEN else &"door/close"

func _target_angle(hinge: Node3D) -> float:
	return -(hinge.get_meta(&"side") as float) * InteractTuning.DOOR_ANGLE if is_passable() else 0.0

func _process(delta: float) -> void:
	for hinge in _hinges:
		hinge.rotation.y = move_toward(hinge.rotation.y, _target_angle(hinge), InteractTuning.DOOR_SPEED * delta)

func _physics_process(_delta: float) -> void:
	if state != CLOSED or not opens_for_creatures or not hub.is_host() or not hub.is_open:
		return
	if creature_near():
		hub.set_state(key, OPEN)

func creature_near() -> bool:
	return get_tree().get_nodes_in_group(&"creatures").any(func(c: Node) -> bool:
		return c is Node3D and c.global_position.distance_to(global_position) < InteractTuning.CREATURE_DOOR_RANGE)

func is_doorway_busy(count_creatures := true) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(opening.x - 0.1, opening.y - 0.1, THICKNESS + 0.1)
	query.shape = box
	query.collision_mask = BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
	query.transform = global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * opening.y * 0.5)
	if not get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
		return true
	return count_creatures and creature_near()
