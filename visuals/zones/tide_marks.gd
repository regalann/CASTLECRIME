class_name TideMarks
extends Node
## Suyun bastığı bodrumun taşına, zeminine ve tavanına su çizgisini, yosunu, midyeleri ve suyun oynayan ışığını verir.
## Hepsini gölgelendirici çizer (`tide_marks.gdshaderinc`); burası suyun nereye kadar çıktığını ve şimdi nerede olduğunu söyler.

const PARAMETER := &"tide"
const REACH := 2.0    # m, ışığın su çizgisinin üstünde vardığı yer; gölgelendiricideki `REACH` ile aynıdır

var _water: TideWater
var _paints: Array[ShaderMaterial] = []
var _shown := -1.0

func setup(castle: Node3D, water: TideWater, puddles: Puddles = null) -> void:
	_water = water
	_paints = paints(castle)
	if puddles and puddles.sea_paint:
		_paints.append(puddles.sea_paint)
	_tell()

func _process(_delta: float) -> void:
	if _water and _water.level != _shown:
		_tell()

func _tell() -> void:
	_shown = _water.level
	var top := _water.floor_y + CastleTuning.TIDE_DEPTH
	for paint in _paints:
		paint.set_shader_parameter(PARAMETER, Vector4(_water.floor_y, top, _water.floor_y + _water.height(), _water.level))

## Şatonun taş ve ahşap boyaları. Hepsi birkaç tanedir, bütün şato paylaşır; suyun girmediği kat yüksekliğinden belli olur.
static func paints(castle: Node3D) -> Array[ShaderMaterial]:
	var seen: Dictionary[ShaderMaterial, bool] = {}
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.get_surface_override_material_count():
			var paint := mesh.get_surface_override_material(i) as ShaderMaterial
			if paint and not seen.has(paint):
				seen[paint] = paint.shader != null and paint.shader.get_shader_uniform_list().any(func(u: Dictionary) -> bool: return u.name == PARAMETER)
	var out: Array[ShaderMaterial] = []
	out.assign(seen.keys().filter(func(paint: ShaderMaterial) -> bool: return seen[paint]))
	return out
