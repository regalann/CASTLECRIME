class_name TideWater
extends MeshInstance3D
## Mahzeni basan su. `rising` açılınca kabarır, kapanınca çekilir; çekilince birikintiler (`Puddles`) ve ıslak taş (`TideMarks`) kalır.

const RISE_TIME := 4.0    # sn
const CELL := 0.5         # m, dalga ağının karesi

var rising := false
## 0 kuru, 1 en yüksek.
var level := 0.0

## Suyun bastığı zemin, dünyada (m).
var floor_y := 0.0
var _zone: AABB

func setup(zone: AABB, theme: CastleTheme) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(zone.size.x, zone.size.z)
	plane.subdivide_width = ceili(zone.size.x / CELL)
	plane.subdivide_depth = ceili(zone.size.z / CELL)
	mesh = plane
	material_override = paint(theme)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 0.5
	_zone = zone
	floor_y = zone.position.y
	global_position = Vector3(zone.get_center().x, floor_y, zone.get_center().z)
	hide()

## Nokta suyun altında mı?
func covers(point: Vector3) -> bool:
	return visible and point.y < global_position.y and _zone.has_point(Vector3(point.x, _zone.get_center().y, point.z))

## Yerden yüksekliği (m).
func height() -> float:
	return smoothstep(0.0, 1.0, level) * CastleTuning.TIDE_DEPTH

static func paint(theme: CastleTheme) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("water.gdshader")
	m.set_shader_parameter(&"shallow", Color("3aa8a2").lerp(theme.ambient, 0.25))
	m.set_shader_parameter(&"deep", Color("0a3040").lerp(theme.sky_top, 0.35))
	return m

func _process(delta: float) -> void:
	level = move_toward(level, 1.0 if rising else 0.0, delta / RISE_TIME)
	visible = level > 0.0
	global_position.y = floor_y + height()
