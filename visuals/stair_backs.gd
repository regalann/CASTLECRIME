class_name StairBacks
extends MultiMeshInstance3D
## Merdivenin arkası modelde dümdüz bir levhadır; üstüne şatonun duvarı giydirilir, altına giren merdiveni değil
## duvarı görür. Arkası zaten duvara dayanan merdivene konmaz.

const WIDTH := 0.75         # 4 m'lik duvarın 3 m'lik merdivene sığması
const HIGH := 0.98          # tepesi üst katın döşemesiyle ve son basamakla aynı düzleme gelip kırpışmasın
const DEEP := 0.55          # duvarın kalınlığının payı
const BACK := 3.0           # m, merdivenin ortasından arkasına
const PLASTER := 0.25       # m, duvar modelinde sıvanın ortadan uzaklığı

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var wall := LevelKit.create(&"structure/wall")
	var model: Mesh = (wall.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	wall.free()
	var backs := places(layout)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = model
	multimesh.instance_count = backs.size()
	for i in backs.size():
		multimesh.set_instance_transform(i, backs[i])
	material_override = CastlePaint.material(theme, (model.surface_get_material(0) as BaseMaterial3D).albedo_texture)

static func places(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for stairs in layout.stairs:
		var turn := Basis(Vector3.UP, deg_to_rad(stairs.yaw))
		var behind := stairs.pos + turn * Vector3(0, 1, -BACK - 0.8)
		if layout.room_at(behind) != layout.room_at(stairs.pos + Vector3.UP):
			continue
		var at := stairs.pos + turn * Vector3(0, 0, -BACK + PLASTER * DEEP - 0.01)
		out.append(Transform3D(turn * Basis.from_scale(Vector3(WIDTH, HIGH, DEEP)), at))
	return out
