class_name CardFan
extends MeshInstance3D
## Oturan oyuncunun elindeki kâğıtlar: ötekiler yalnızca arkalarını ve sayısını görür.
## Başlangıcı kâğıtların tutulduğu alt uçtur; yelpaze +Y'ye açılır, yüzleri +Z'ye bakar.

const CARD := Vector2(0.10, 0.15)   # m; gerçeğinden biraz büyük, uzaktan da okunsun
const LAYER := 0.0014                 # m, iki kâğıdın arası
const STEP := 11.0                    # derece, iki kâğıdın arası; çok kâğıtta sıkışır
const WIDEST := 96.0                  # derece
const PAPER := Color("f3ead6")
const BACK := Color("9c2f3a")

var count := 0: set = _set_count

static var _material: StandardMaterial3D

func _set_count(value: int) -> void:
	value = clampi(value, 0, 13)
	if value == count:
		return
	count = value
	visible = count > 0
	mesh = _build(count) if count > 0 else null

static func _build(cards: int) -> ArrayMesh:
	if _material == null:
		_material = StandardMaterial3D.new()
		_material.vertex_color_use_as_albedo = true
		_material.vertex_color_is_srgb = true
		_material.roughness = 0.7
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_material)
	var step := minf(STEP, WIDEST / maxf(cards - 1, 1))
	for i in cards:
		var angle := deg_to_rad((cards - 1) * 0.5 * step - i * step)
		var at := Transform3D(Basis(Vector3.BACK, angle), Vector3(0.0, 0.0, i * LAYER))
		_quad(tool, at, Vector2.ZERO, CARD, 0.0002, PAPER)
		_quad(tool, at, Vector2.ZERO, CARD, -0.0002, PAPER)
		_quad(tool, at, Vector2(0.0, CARD.x * 0.09), CARD - Vector2.ONE * CARD.x * 0.18, -0.0005, BACK)
		_diamond(tool, at, CARD.x * 0.24, -0.0008)
	return tool.commit()

## Alt kenarının ortası tutulan uçtan low kadar yukarıda dikdörtgen. z'si artıysa öne, eksiyse arkaya bakar.
static func _quad(tool: SurfaceTool, at: Transform3D, low: Vector2, size: Vector2, z: float, color: Color) -> void:
	var half := size.x * 0.5
	_face(tool, at, [Vector2(low.x - half, low.y), Vector2(low.x - half, low.y + size.y), Vector2(low.x + half, low.y + size.y), Vector2(low.x + half, low.y)], z, color)

static func _diamond(tool: SurfaceTool, at: Transform3D, half: float, z: float) -> void:
	var middle := CARD.y * 0.5
	_face(tool, at, [Vector2(-half, middle), Vector2(0.0, middle + half * 1.5), Vector2(half, middle), Vector2(0.0, middle - half * 1.5)], z, PAPER)

## corners: önden bakınca saat yönünde.
static func _face(tool: SurfaceTool, at: Transform3D, corners: Array[Vector2], z: float, color: Color) -> void:
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if z < 0.0:
		order.reverse()
	for i in order:
		tool.set_color(color)
		tool.set_normal(at.basis.z * signf(z))
		tool.add_vertex(at * Vector3(corners[i].x, corners[i].y, z))
