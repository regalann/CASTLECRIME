class_name MirrorGlass
extends Node3D
## Bir aynanın camı. Modellerdeki `mirror_glass` parçasına takılır: parçanın başlangıcı camın ortası, +Z'si yüzüdür.
## Yakından bakana o anki yansımayı (`MirrorEye`), uzaktan bakana şato kurulurken çekilmiş görüntüyü gösterir.

const PART := "mirror_glass"
const LAYER := 1 << 13     # yansımanın kamerası camların kendisini görmez
const FACING := 0.82       # cama en çok 35 derece yandan bakan, yüzünü ekranının içinde görür
const LOW := 0.09          # m, duvara yaslanan ayna alt kenarının altından bu kadar yeri de içine sığdırır: cüce ayağını görür

var size := Vector2.ONE
## Yansımanın cam düzleminde kapladığı yer (m) ve ortasının camın ortasından yüksekliği; düz aynada camın kendisidir.
var span := Vector2.ONE
var rise := 0.0
## Yansımanın camdan öteye uzandığı yer (m).
var depth := 12.0
## 0 eski görüntü, 1 o anki yansıma.
var clear := 0.0:
	set(value):
		if value != clear:
			clear = value
			_paint.set_shader_parameter(&"clear", value)
## 1 evin ışıkları yanıyor, 0 elektrik kesik: eski görüntü kararır.
var lit := 1.0:
	set(value):
		if value != lit:
			lit = value
			_paint.set_shader_parameter(&"lit", value)

var _paint := ShaderMaterial.new()
var _on_screen := VisibleOnScreenNotifier3D.new()

## `bend`: lunapark aynasının eğriliği: camın enine ve boyuna kaç kat yer sığdığı, ortasının boğumu, sağa sola salınımı (m).
## Boyuna fazladan sığan yer camın üstündendir; altından alınsaydı döşemenin altı görünürdü.
static func fit(part: MeshInstance3D, reflection: Texture2D, bend := Vector4(1.0, 1.0, 0.0, 0.0)) -> MirrorGlass:
	var glass := MirrorGlass.new()
	var box := part.mesh.get_aabb()
	glass.size = Vector2(box.size.x, box.size.y)
	glass._paint.shader = preload("mirror.gdshader")
	glass._paint.set_shader_parameter(&"seen", reflection)
	var low := LOW if part.global_basis.z.y > 0.001 else 0.0
	bend.y += low / glass.size.y
	glass.span = glass.size * Vector2(maxf(bend.x + absf(bend.z), 1.0), maxf(bend.y, 1.0)) + Vector2(absf(bend.w) * 2.0, 0.0)
	glass.rise = (glass.span.y - glass.size.y) / 2.0 - low
	glass._paint.set_shader_parameter(&"span", glass.span)
	glass._paint.set_shader_parameter(&"bend", bend)
	part.material_override = glass._paint
	part.layers = LAYER
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass._on_screen.aabb = box
	glass._on_screen.layers = LAYER
	glass.add_child(glass._on_screen)
	part.add_child(glass)
	return glass

## Modeli olmayan düz cam; `at` ortasıdır, +Z'si yüzü.
static func sheet(at: Transform3D, wide: Vector2) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = PART
	var quad := QuadMesh.new()
	quad.size = wide
	node.mesh = quad
	node.transform = at.orthonormalized()
	return node

## Yansıtan düzlemin yeri ve yönü, dünyada. Duvara yaslanan ayna dikmiş gibi gösterir: geriye yatık cam tavanı gösterir,
## cücenin gövdesini keserdi. Öne eğilen ayna olduğu gibidir.
func plane() -> Transform3D:
	var place := global_transform.orthonormalized()
	if place.basis.z.y > 0.0:
		var front := (place.basis.z * Vector3(1.0, 0.0, 1.0)).normalized()
		place.basis = Basis(Vector3.UP.cross(front), Vector3.UP, front)
	return place

## Oyuncunun ekranında mı; duvarın arkasındaysa değildir.
func is_on_screen() -> bool:
	return _on_screen.is_on_screen()

## Gözün cama uzaklığı (m); arkasındaysa eksi.
func ahead(eye: Vector3) -> float:
	var place := plane()
	return (eye - place.origin).dot(place.basis.z)

## Gözün camın en yakın yerine uzaklığı (m).
func distance_to(eye: Vector3) -> float:
	var local := plane().affine_inverse() * eye
	return local.distance_to(Vector3(clampf(local.x, -size.x / 2.0, size.x / 2.0), clampf(local.y, -size.y / 2.0, size.y / 2.0), 0.0))

## Göze ne kadar büyük göründüğü; arkasından bakana hiç.
func share(eye: Vector3) -> float:
	return size.x * size.y * maxf(ahead(eye), 0.0) / pow(maxf(eye.distance_to(global_position), 0.3), 3.0)

## Bu kameradan bakan kendi yüzünü görüyor mu. Göz, camda tam karşısına düşen noktada yansır.
func shows_face(camera: Transform3D) -> bool:
	var local := plane().affine_inverse() * camera.origin
	return local.z > 0.0 and absf(local.x) < size.x / 2.0 and absf(local.y) < size.y / 2.0 and camera.basis.z.dot(plane().basis.z) > FACING

## Uzaktan bakana gösterilecek görüntü.
func remember(image: Image) -> void:
	_paint.set_shader_parameter(&"memory", ImageTexture.create_from_image(image))
	var small := image.duplicate() as Image
	small.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
	var light := small.get_pixel(0, 0)
	_paint.set_shader_parameter(&"glow", Vector3(light.r, light.g, light.b))
