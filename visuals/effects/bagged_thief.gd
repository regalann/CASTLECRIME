class_name BaggedThief
extends Node3D
## Sahibin yakalayıp havaya kaldırdığı hırsız: başından ganimet çuvalı geçmiştir, altından bacakları tepinir, tepesinde
## şapkası durur. Gerçek gövde o anda zindana taşındığı için bu bir taklittir; sahip kollarını indirirken toz olur.

const SACK := preload("res://assets/props/loot_sack.glb")
const TIME := 1.2           # sn; animation/human_clips.gd catch
const SHRINK := 0.72        # sahibin kollarına sığsın
const HOLD := Vector3(0.0, -1.35, -0.42)   # m, tutulduğu yere göre ayaklarının yeri
const SACK_SIZE := 2.15
const SACK_TOP := 1.93      # m
const KICK := 17.0          # radyan/sn

var _holder: HumanView
var _hands: Array[BoneAttachment3D] = []
var _cloth := Node3D.new()
var _bones: Skeleton3D
var _size := 1.0
var _age := 0.0

## `holder` sahibin, `thief` yakalananın görüntüsü.
static func lift(parent: Node, holder: HumanView, thief: ThiefView, height: float) -> BaggedThief:
	var bag := BaggedThief.new()
	bag._holder = holder
	bag._size = SHRINK * clampf(height / Tuning.HEIGHT_BASE, 0.45, 1.35)
	bag._hands = [holder.bone_socket(&"LeftHand"), holder.bone_socket(&"RightHand")]
	bag._dress(thief.color, thief.hat)
	holder.tree_exiting.connect(bag._drop)
	parent.add_child(bag)
	bag._process(0.0)
	return bag

func _dress(color: Color, hat: String) -> void:
	var legs := ThiefView.MODEL.instantiate()
	add_child(legs)
	_bones = legs.find_children("*", "Skeleton3D")[0]
	var mesh: MeshInstance3D = _bones.get_node(^"Body")
	for i in mesh.mesh.get_surface_count():
		var material: StandardMaterial3D = mesh.mesh.surface_get_material(i)
		if material.resource_name == "player_color":
			material = material.duplicate()
			material.albedo_color = color
			mesh.set_surface_override_material(i, material)
	# Kolları ve beli çuvaldan dışarı çıkmasın.
	for bone: StringName in [&"LeftShoulder", &"RightShoulder"]:
		_bones.set_bone_pose_scale(_bones.find_bone(bone), Vector3.ONE * 0.01)
	_bones.set_bone_pose_scale(_bones.find_bone(&"Spine"), Vector3(0.45, 1.0, 0.45))
	_cloth.position.y = SACK_TOP
	add_child(_cloth)
	var sack: Node3D = SACK.instantiate()
	sack.rotation.x = PI
	sack.scale = Vector3.ONE * SACK_SIZE
	_cloth.add_child(sack)
	if hat:
		var top: Node3D = (load("res://assets/characters/%s.glb" % hat) as PackedScene).instantiate()
		_cloth.add_child(top)
		for part: MeshInstance3D in top.find_children("*", "MeshInstance3D", true, false):
			top.position.y = maxf(top.position.y, -part.get_aabb().position.y - 0.03)

func _process(delta: float) -> void:
	_age += delta
	if _age >= TIME:
		_vanish()
		return
	var wriggle := sin(_age * KICK)
	for i in 2:
		var swing := sin(_age * KICK + PI * i)
		_bend(&"LeftUpperLeg" if i == 0 else &"RightUpperLeg", -0.35 - 0.75 * swing)
		_bend(&"LeftLowerLeg" if i == 0 else &"RightLowerLeg", 0.9 + 0.7 * cos(_age * KICK + PI * i))
	_cloth.scale = Vector3(1.0 + 0.05 * wriggle, 1.0 - 0.05 * wriggle, 1.0 + 0.05 * wriggle)
	_cloth.rotation = Vector3(0.10 * sin(_age * 11.0), 0.0, 0.12 * sin(_age * 13.0 + 1.0))
	var turned := Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.16 * sin(_age * 8.0))
	var between := (_hands[0].global_position + _hands[1].global_position) / 2.0
	var facing := _holder.global_basis.orthonormalized() * turned
	global_transform = Transform3D(facing.scaled(Vector3.ONE * _size * minf(0.4 + _age * 5.0, 1.0)), between).translated_local(HOLD)

func _bend(bone: StringName, angle: float) -> void:
	var i := _bones.find_bone(bone)
	_bones.set_bone_pose_rotation(i, _bones.get_bone_rest(i).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, angle))

func _vanish() -> void:
	var middle := global_transform * Vector3(0.0, 1.35, 0.0)
	Particles.puff(get_parent(), middle, 14, 1.0, WorldEffects.DUST, 1.6)
	Particles.burst(get_parent(), middle, 8, 0.7, Particles.star_mesh(0.11), Color("ffe27a"), 2.6, 3.0)
	_drop()

## Silinen düğümün `_process`i o kare bir daha çalışır; tutan eller sahneden çıkmışsa yerlerini soramaz.
func _drop() -> void:
	set_process(false)
	queue_free()
