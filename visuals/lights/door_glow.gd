class_name DoorGlow
extends Node3D
## Kapalı kapının altından sızan fener ışığı. Ev sahibi kapının ardındayken öbür yanda, yerde ince sıcak bir şerit
## belirir; yaklaştıkça parlar, o yürüdükçe kayar, kapının dibine gelince içinde ayaklarının gölgesi görünür.

const FAR := 4.5      # m, fener kapıya bundan yakınken
const NEAR := 1.4
const FEET := 2.4     # m, ayakların gölgesi bundan yakındayken
const LENGTH := 1.5   # m, şeridin odaya uzandığı yer
const PACE := 3.5     # /sn
const LIFT := 0.035   # m, halının ve yerdekilerin üstünde

var lantern: OwnerLantern

var _doors: Array[Door] = []
var _glow: Dictionary[Door, float] = {}
var _strips: Dictionary[Door, MeshInstance3D] = {}

func _ready() -> void:
	top_level = true
	global_transform = Transform3D.IDENTITY
	_doors.assign(get_tree().root.find_children("*", "Door", true, false))

func _process(delta: float) -> void:
	var lamp := lantern.light.global_position
	var lit := lantern.light.is_visible_in_tree()
	for door in _doors:
		if not is_instance_valid(door):
			continue
		var goal := 0.0
		if lit and not door.is_passable():
			goal = smoothstep(FAR, NEAR, lamp.distance_to(door.global_position + Vector3.UP))
			if goal > 0.0 and not _reaches(door, lamp):
				goal = 0.0
		var now := move_toward(_glow.get(door, 0.0), goal, delta * PACE)
		if now > 0.0:
			_glow[door] = now
			_lay(door, lamp, now)
		elif door in _strips:
			_glow.erase(door)
			_strips[door].hide()

func strength(door: Door) -> float:
	return _glow.get(door, 0.0)

## Fenerle kapının arasında duvar yok.
func _reaches(door: Door, lamp: Vector3) -> bool:
	var front := door.to_global(Vector3(0.0, 0.3, signf(door.to_local(lamp).z) * 0.3))
	var query := PhysicsRayQueryParameters3D.create(lamp, front, BodyTuning.SOLID)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()

func _lay(door: Door, lamp: Vector3, now: float) -> void:
	if door not in _strips:
		_strips[door] = strip()
		add_child(_strips[door])
	var shown := _strips[door]
	shown.show()
	var at := door.to_local(lamp)
	var side := -1.0 if at.z > 0.0 else 1.0
	shown.global_transform = door.global_transform * Transform3D(Basis.from_scale(Vector3(door.opening.x * side, 1.0, LENGTH * side)), Vector3(0.0, LIFT, side * Door.THICKNESS * 0.5))
	var feet := door.to_local(lantern.holder.global_position)
	shown.set_instance_shader_parameter(&"width", door.opening.x)
	shown.set_instance_shader_parameter(&"strength", now)
	shown.set_instance_shader_parameter(&"behind", Vector4(at.x * side, 0.45 + absf(at.z) * 0.6, feet.x * side, smoothstep(FEET, 0.8, absf(feet.z))))

static func strip() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Particles.keep([&"door_glow"], func() -> Resource:
		var plane := PlaneMesh.new()
		plane.size = Vector2.ONE
		plane.center_offset = Vector3(0.0, 0.0, 0.5)
		var paint := ShaderMaterial.new()
		paint.shader = preload("door_glow.gdshader")
		plane.material = paint
		return plane)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
