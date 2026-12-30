class_name ItemGrips
extends RefCounted
## Küçük eşyaların elde tutulduğu yer. Tabloda olmayan eşya tabanının ortasıyla avucun üstünde durur.

const PALM := HandGrip.Kind.PALM
const FIST := HandGrip.Kind.FIST
const STEM := HandGrip.Kind.STEM
const PINCH := HandGrip.Kind.PINCH

## Etiket -> [duruş, tutulan yer (m, modelin tabanının ortasından), açısı (derece), sapın yarıçapı (m), dönüş (derece)].
## Açı, `HandGrip.at` eksenlerinin eşyanınkilere göre dönüşüdür; dönüş `HandGrip.turned`.
const TABLE: Dictionary[StringName, Array] = {
	&"scepter": [FIST, Vector3(0.0, 0.125, 0.0), Vector3.ZERO, 0.013, 0.0],
	&"candelabra_silver": [STEM, Vector3(0.0, 0.105, 0.0), Vector3.ZERO, 0.020, 0.0],
	&"golden_ladle": [FIST, Vector3(0.0, 0.022, -0.095), Vector3(90, 0, 0), 0.008, 0.0],
	&"dagger": [FIST, Vector3(0.0, 0.019, -0.105), Vector3(90, 0, 0), 0.013, 0.0],
	&"sword_jeweled": [FIST, Vector3(0.0, 0.115, 0.0), Vector3.ZERO, 0.013, 0.0],
	&"hand_mirror": [FIST, Vector3(0.0, 0.019, 0.105), Vector3(-90, 0, 0), 0.012, 180.0],
	&"goblet_gold": [STEM, Vector3(0.0, 0.060, 0.0), Vector3.ZERO, 0.018, 0.0],
	&"teapot_silver": [STEM, Vector3(-0.1755, 0.110, 0.0), Vector3.ZERO, 0.012, 0.0],
	&"silver_jug": [STEM, Vector3(0.0, 0.210, -0.100), Vector3(0, -90, 0), 0.009, 0.0],
	&"necklace": [STEM, Vector3(0.0, 0.012, -0.148), Vector3(-90, 0, 0), 0.008, 180.0],
	&"key": [FIST, Vector3(0.015, 0.101, 0.0), Vector3(0, 0, -90), 0.026, 0.0],
	&"safe_key": [FIST, Vector3(-0.064, 0.0585, 0.0), Vector3(0, 180, -90), 0.017, 0.0],
	&"fish": [FIST, Vector3(0.0, 0.050, -0.100), Vector3(90, 0, 0), 0.017, 0.0],
	&"corn": [STEM, Vector3(0.0, 0.055, 0.0), Vector3.ZERO, 0.030, 0.0],
	&"milk": [STEM, Vector3(0.0, 0.080, 0.0), Vector3.ZERO, 0.055, 130.0],
	&"wet_rag": [FIST, Vector3(0.0, 0.350, 0.160), Vector3(0, 180, 0), 0.006, 0.0],
	&"painting_cat": [PINCH, Vector3.ZERO, Vector3.ZERO, 0.036, 0.0],
	&"painting_portrait": [PINCH, Vector3.ZERO, Vector3.ZERO, 0.038, 0.0],
	&"pirate_map": [PINCH, Vector3(0.0, 0.040, 0.0), Vector3.ZERO, 0.008, 0.0],
}
## Avucun üstünde duran eşyanın yüzü, tutan kendi gözünden bakarken biraz yandan ona döner.
const FACES_ME := 165.0

## size: eşyanın kutusu (m), tabanının ortası sıfırdadır.
static func of(tag: StringName, size: Vector3) -> HandGrip:
	if tag not in TABLE:
		return HandGrip.new(PALM, Transform3D.IDENTITY, 0.0, deg_to_rad(FACES_ME))
	var row: Array = TABLE[tag]
	var at := Transform3D(Basis.from_euler((row[2] as Vector3) * (PI / 180.0)), row[1])
	var box := at.affine_inverse() * AABB(Vector3(-size.x * 0.5, 0.0, -size.z * 0.5), size)
	return HandGrip.new(row[0], at, row[3], deg_to_rad(row[4]), -box.position.y)
