class_name Turf
extends Node3D
## Kısa çim: çimenli her karede yerden biten tutamlar. Yalnız bakanın çevresinde görünür, uzaklaştıkça yere iner; uzağı
## döşemenin fırça izleri sürdürür. Patikada bitmez (`TrailMap`), düşük kalitede hiç yoktur.

const TUFTS := 260        # bir karede (16 m²)
const KINDS := 4          # ayrı dağılım
const REACH: Dictionary[CastleAtmosphere.Quality, float] = {
	CastleAtmosphere.Quality.LOW: 0.0, CastleAtmosphere.Quality.MEDIUM: 12.0, CastleAtmosphere.Quality.HIGH: 17.0,
}
const HALF := LevelLayout.CELL * 0.7072

var paint: ShaderMaterial

var _quality := -1

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	paint = ShaderMaterial.new()
	paint.shader = preload("../materials/turf.gdshader")
	paint.set_shader_parameter(&"grass", theme.grass)
	TrailMap.of(layout).wear(paint)
	var spots := cells(layout)
	if spots.is_empty():
		return
	var random := RandomNumberGenerator.new()
	random.seed = 17
	var kinds: Array[MultiMesh] = []
	var mesh := MeadowMesh.blades()
	for i in KINDS:
		var grown: Array[Transform3D] = []
		for k in TUFTS:
			var at := Vector3(random.randf_range(-2.0, 2.0), 0.0, random.randf_range(-2.0, 2.0))
			grown.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.6, 1.15)), at))
		var patch := LowPoly.many(mesh, grown, paint, [Color.WHITE])
		kinds.append(patch.multimesh)
		patch.free()
	for i in spots.size():
		var patch := MultiMeshInstance3D.new()
		patch.multimesh = kinds[i % KINDS]
		patch.material_override = paint
		patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		patch.position = spots[i]
		add_child(patch)

## Çimenli karelerin ortaları.
static func cells(layout: LevelLayout) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for room in layout.rooms:
		if room.floor_model != LevelLayout.GRASS:
			continue
		for cell in room.cells:
			if layout.has_floor(room.level, cell.x, cell.y):
				out.append(Vector3((cell.x + 0.5) * LevelLayout.CELL, room.floor_y() + YardMeadow.GROUND, (cell.y + 0.5) * LevelLayout.CELL))
	return out

func _process(_delta: float) -> void:
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	var quality := atmosphere.quality if atmosphere else CastleAtmosphere.Quality.MEDIUM
	if quality == _quality:
		return
	_quality = quality
	visible = REACH[quality] > 0.0
	paint.set_shader_parameter(&"reach", REACH[quality])
	for patch: MultiMeshInstance3D in get_children():
		patch.visibility_range_end = REACH[quality] + HALF
