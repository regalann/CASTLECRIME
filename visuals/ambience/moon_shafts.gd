class_name MoonShafts
extends MultiMeshInstance3D
## Ayın vurduğu pencerelerden odaya süzülen ışık. Yerdeki ay lekesiyle aynı yöne iner, tek seferde çizilir.

## Pencere modellerinin açıklığı: x duvar boyunca, y zeminden.
const OPENINGS: Dictionary[StringName, Rect2] = {
	&"wall_window_open": Rect2(-0.70, 1.25, 1.40, 1.40),
	&"wall_archedwindow_open": Rect2(-0.95, 0.95, 1.90, 1.75),
	&"wall_archedwindow_gated": Rect2(-0.95, 0.95, 1.90, 1.75),
}
const HALF_WALL := 0.33       # m
const SKY := 14.0             # m, pencerenin önünde aya doğru açık olması gereken yol
const LONGEST := 10.0         # m

var _moon: DirectionalLight3D

## `castle`: şatonun dönüşü; huzmeler onun eksenlerinde hesaplanır.
func setup(layout: LevelLayout, moon: DirectionalLight3D, castle := Basis.IDENTITY) -> void:
	_moon = moon
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var paint := ShaderMaterial.new()
	paint.shader = preload("moon_shaft.gdshader")
	var shafts := beams(layout, -moon.global_basis.z * castle)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = box
	multimesh.instance_count = shafts.size()
	for i in shafts.size():
		multimesh.set_instance_transform(i, shafts[i])
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_process(0.0)

## Gün ağardıkça ayın rengi değişir, huzmeler de ona uyar.
func _process(_delta: float) -> void:
	var tint := _moon.light_color * _moon.light_energy
	if material_override.get_shader_parameter(&"tint") != tint:
		material_override.set_shader_parameter(&"tint", tint)

## Huzmelerin kutuları: x ve y pencerenin eni ile boyu, z ışığın yolu. `way` ay ışığının yönüdür.
static func beams(layout: LevelLayout, way: Vector3) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for face in CastleWalls.faces(layout):
		if not OPENINGS.has(face.model) or CastleWalls.is_outdoors(face.front) or not CastleWalls.is_outdoors(face.back):
			continue
		var into := way * face.at.basis      # pencerenin eksenlerinde: x sağa, y yukarı, z odaya
		if into.z < 0.2:
			continue
		# Kalın duvardan eğik geçen ışık daralır: dış ağızdan giren, iç ağza kayarak varır.
		var slide := Vector2(into.x, into.y) * (HALF_WALL * 2.0 / into.z)
		var hole := OPENINGS[face.model]
		var lit := hole.intersection(Rect2(hole.position + slide, hole.size))
		if not lit.has_area():
			continue
		var middle := lit.get_center()
		var enters := face.at * Vector3(middle.x - slide.x, middle.y - slide.y, -HALF_WALL)
		if CastleWalls.clear_path(layout, enters, -way, SKY) < SKY:
			continue
		var leaves := face.at * Vector3(middle.x, middle.y, HALF_WALL)
		var length := CastleWalls.clear_path(layout, leaves, way, LONGEST)
		out.append(Transform3D(Basis(face.at.basis.x * lit.size.x, Vector3.UP * lit.size.y, way * length), leaves + way * length / 2.0))
	return out
