class_name FaceParts
extends BoneAttachment3D
## Modelde olmayan göz kapakları ve konuşan ağız. Head kemiğine takılır.
## Kapak, gözün üstünde dönen yarım küredir: açıkken kafanın içinde kalır.

const LID_OPEN := -95.0
const LID_CLOSED := 80.0

## Yalnızca sağ gözün kapalılığı (0-1); express'in değerinden büyükse geçerlidir.
var wink := 0.0
## Kapaklar kapalıyken sol gözün aralık kalan payı (0-1): tek gözü açık uyuyan.
var peek := 0.0

var _lids: Array[MeshInstance3D] = []
var _lid_size := Vector3.ONE
var _mouth: MeshInstance3D
var _mouth_size := Vector3.ONE

## eye: sol gözün Head kemiğine göre yeri, eye_size: yarıçapları; mouth_size sıfırsa ağız yoktur.
static func attach(skeleton: Skeleton3D, eye: Vector3, eye_size: Vector3, lid_color: Color,
		mouth := Vector3.ZERO, mouth_size := Vector3.ZERO) -> FaceParts:
	var face := FaceParts.new()
	face.name = "Face"
	skeleton.add_child(face)
	face.bone_name = "Head"
	face._lid_size = eye_size
	# Kemiğin kendi eksenleri modelinkinden farklı olabilir (kedide öyle); parçalar model ekseninde durur.
	var straight := Node3D.new()
	straight.basis = skeleton.get_bone_global_rest(skeleton.find_bone("Head")).basis.inverse()
	face.add_child(straight)
	for side: float in [1.0, -1.0]:
		var lid := _blob(lid_color, true)
		lid.position = Vector3(eye.x * side, eye.y, eye.z)
		straight.add_child(lid)
		face._lids.append(lid)
	if mouth_size != Vector3.ZERO:
		face._mouth = _blob(Color("3a1218"), false)
		face._mouth.position = mouth
		face._mouth_size = mouth_size
		straight.add_child(face._mouth)
	face.express(0.0, 0.0)
	return face

## lids: 0 açık, 1 kapalı. open: ağız, 0-1.
func express(lids: float, open: float) -> void:
	for i in _lids.size():
		var shut := clampf(maxf(lids, wink) if i == 1 else lids * (1.0 - peek), 0.0, 1.0)
		var angle := deg_to_rad(lerpf(LID_OPEN, LID_CLOSED, shut))
		_lids[i].visible = shut > 0.02
		_lids[i].basis = Basis.from_scale(_lid_size) * Basis(Vector3.RIGHT, angle)
	if _mouth:
		_mouth.visible = open > 0.03
		_mouth.basis = Basis.from_scale(_mouth_size * Vector3(lerpf(0.75, 1.0, open), maxf(open, 0.03), 1.0))

func set_layers(cast: GeometryInstance3D.ShadowCastingSetting) -> void:
	for lid in _lids:
		lid.cast_shadow = cast
	if _mouth:
		_mouth.cast_shadow = cast

static func _blob(color: Color, half: bool) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.0 if half else 2.0
	mesh.is_hemisphere = half
	mesh.radial_segments = 12
	mesh.rings = 4
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = material
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node
