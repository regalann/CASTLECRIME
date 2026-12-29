class_name BodyStretch
extends RefCounted
## Hırsızın iskeletini istenen boya uzatır ya da kısaltır; cüceden deve aynı model kullanılır.
## 1,00 - 2,70 m arasında baş hiç değişmez, uzayan yalnızca gövde, kol ve bacaktır.
## Cücede her şey küçülür ki baş gövdeye girmesin; devde kalınlaşır ki kollar ve bacaklar ip gibi kalmasın.
## Kemik dönüşlerine dokunmaz; konum izi içermeyen animasyonlarla birlikte çalışır.

## Normal boyda uzamayan bölümler: baş ve ayak bileğinin altı (m).
## HEAD, Head kemiğinin kendi ölçüsündedir: kemik baş ile birlikte büyüdüğü için altındaki şapka hep HEAD'e konur.
const HEAD := 0.40
const ANKLE := 0.10

# Boya göre biçim: [boy (m), başın katı, kalınlığın katı]. Aradaki boylar doğrusal geçer, dışındakiler uçtaki gibi kalır.
# Kalınlık gövdeyi, kolu, bacağı, eli ve ayağı büyütür; oyuncunun çarpışma yarıçapını (BodyTuning.RADIUS) aşmaz.
const SHAPE := [
	[0.50, 0.5, 0.5],
	[1.00, 1.0, 1.0],
	[1.85, 1.0, 1.0],
	[2.70, 1.0, 1.1],
	[7.25, 1.7, 1.9],
]
## Kollar bacak ve gövdeden az uzar ya da kısalır; hiçbir boyda yere değmez.
const ARM_SHARE := 0.8

# Üst kemiğe göre yeri kendi boyunca uzayanlar
const UPRIGHT: Array[StringName] = [
	&"Spine", &"Chest", &"Neck", &"Head", &"LeftShoulder", &"RightShoulder",
	&"LeftLowerLeg", &"RightLowerLeg", &"LeftFoot", &"RightFoot",
]
const ARMS: Array[StringName] = [
	&"LeftLowerArm", &"RightLowerArm", &"LeftHand", &"RightHand",
]
# Yalnızca kalınlıkla açılanlar: omuz ve kalça genişliği
const SIDES: Array[StringName] = [
	&"LeftUpperArm", &"RightUpperArm", &"LeftUpperLeg", &"RightUpperLeg",
]
# Ağı kemik boyunca uzamayanlar; baş zaten kemiğiyle büyür
const ENDS: Array[StringName] = [
	&"LeftHand", &"RightHand", &"LeftFoot", &"RightFoot",
]
const SLEEVES: Array[StringName] = [
	&"LeftUpperArm", &"RightUpperArm", &"LeftLowerArm", &"RightLowerArm",
]
# Parmakların yeri de ağı da el gibi her yönde eşit büyür; yoksa cücede ve devde elden koparlar
const FINGERS: Array[StringName] = [
	&"LeftThumbProximal", &"LeftThumbDistal", &"RightThumbProximal", &"RightThumbDistal",
	&"LeftIndexProximal", &"LeftIndexDistal", &"RightIndexProximal", &"RightIndexDistal",
	&"LeftMiddleProximal", &"LeftMiddleDistal", &"RightMiddleProximal", &"RightMiddleDistal",
	&"LeftRingProximal", &"LeftRingDistal", &"RightRingProximal", &"RightRingDistal",
	&"LeftLittleProximal", &"LeftLittleDistal", &"RightLittleProximal", &"RightLittleDistal",
]
const SOURCE := &"stretch_source"

## Bu boyda başın yüksekliği (m).
static func head_height(height: float) -> float:
	return HEAD * _shape(height, 1)

## Bu boyda ayak bileğinin yerden yüksekliği (m).
static func ankle_height(height: float) -> float:
	return ANKLE * girth(height)

## Gövdenin, kolların ve bacakların normal boya göre kalınlığı.
static func girth(height: float) -> float:
	return _shape(height, 2)

## Başın ve ayağın dışında kalan gövdenin uzama katı.
static func body_scale(height: float) -> float:
	return (height - head_height(height) - ankle_height(height)) / (Tuning.HEIGHT_BASE - HEAD - ANKLE)

static func apply(skeleton: Skeleton3D, height: float) -> void:
	var k := body_scale(height)
	var wide := girth(height)
	var arm := wide * lerpf(1.0, k / wide, ARM_SHARE)
	var hips := skeleton.find_bone(&"Hips")
	var at := skeleton.get_bone_rest(hips).origin
	at.y = ankle_height(height) + (at.y - ANKLE) * k
	skeleton.set_bone_pose_position(hips, at)
	for bone in UPRIGHT:
		# Kemiklerin boyu kendi Y eksenindedir.
		_move(skeleton, bone, Vector3(wide, k, wide))
	for bone in ARMS:
		_move(skeleton, bone, Vector3(wide, arm, wide))
	for bone in SIDES:
		_move(skeleton, bone, Vector3.ONE * wide)
	for bone in FINGERS:
		_move(skeleton, bone, Vector3.ONE * wide)
	# Baş, altında kemik olmadığı için kemiğiyle birlikte büyür; şapka ve yüz de onu izler.
	skeleton.set_bone_pose_scale(skeleton.find_bone(&"Head"), Vector3.ONE * _shape(height, 1))
	for child in skeleton.get_children():
		if child is MeshInstance3D and child.skin:
			_thicken(child, skeleton, wide, k, arm)

static func _shape(height: float, column: int) -> float:
	for i in range(1, SHAPE.size()):
		if height <= SHAPE[i][0]:
			return clampf(remap(height, SHAPE[i - 1][0], SHAPE[i][0], SHAPE[i - 1][column], SHAPE[i][column]),
					minf(SHAPE[i - 1][column], SHAPE[i][column]), maxf(SHAPE[i - 1][column], SHAPE[i][column]))
	return SHAPE[-1][column]

static func _move(skeleton: Skeleton3D, bone: StringName, share: Vector3) -> void:
	var index := skeleton.find_bone(bone)
	skeleton.set_bone_pose_position(index, skeleton.get_bone_rest(index).origin * share)

## Kalınlık kemiğe değil, ağın kemiğe bağlandığı yere yazılır. Böylece alttaki kemikler,
## elde tutulan eşya ve animasyonun ölçüleri büyümeden yalnızca görüntü kalınlaşır.
static func _thicken(mesh: MeshInstance3D, skeleton: Skeleton3D, wide: float, body: float, arm: float) -> void:
	if not mesh.skin.has_meta(SOURCE):
		# Skin bütün hırsızlarda ortaktır; her birinin boyu ayrı olduğu için kopyası kullanılır.
		var own := mesh.skin.duplicate() as Skin
		own.set_meta(SOURCE, mesh.skin)
		mesh.skin = own
	var source := mesh.skin.get_meta(SOURCE) as Skin
	for i in source.get_bind_count():
		var bone := source.get_bind_name(i)
		if bone == &"":
			bone = skeleton.get_bone_name(source.get_bind_bone(i))
		var size := Vector3(wide, body, wide)
		if bone == &"Head":
			size = Vector3.ONE
		elif bone in ENDS or bone in FINGERS:
			size.y = wide
		elif bone in SLEEVES:
			size.y = arm
		mesh.skin.set_bind_pose(i, Transform3D(Basis.from_scale(size)) * source.get_bind_pose(i))
