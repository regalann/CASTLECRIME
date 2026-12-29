class_name WantedSheet
extends SubViewport
## "Aranıyor" afişlerinin baskısı: ekibin yüzleri, adları ve ödülleri yan yana, tek resimde. Bir kare çizilir, resmi
## `printed` ile verir ve kendini siler. Kâğıdı `materials/poster.gdshader` çizer.

signal printed(picture: ImageTexture)

const COLUMN := Vector2i(320, 430)       # bir afişin baskısı, ekran noktası
const WIDE := 0.92                       # m, bir afişin eninde görünen
const NECK := -0.25                      # m, boynun afişin ortasından yüksekliği
const TALLEST := 0.60                     # m, başıyla şapkası; uzun şapkalı biraz küçülür ki yazıyı kapatmasın
const INK := Color("3a2418")
## Fotoğraf çekilirken yakalandıkları hâl: göz kapağı ve ağız (0-1), sonra başın eğimi ve dönüşü (radyan).
const FACES: Array[Vector4] = [
	Vector4(0.0, 1.0, 0.10, -0.25), Vector4(0.52, 0.0, -0.08, 0.15), Vector4(0.0, 0.0, 0.0, 0.38),
	Vector4(0.30, 0.55, 0.16, 0.0), Vector4(0.0, 0.35, -0.14, -0.12),
]
const TITLE := 56.0
const NAME := 38.0
const REWARD := 34.0

var _crew: Array[NetPlayer] = []
var _worth: Array[int] = []

## Baskıda sütun, oyuncunun sırasıdır (`slot`).
static func make(crew: Array[NetPlayer], worth: Array[int]) -> WantedSheet:
	var sheet := WantedSheet.new()
	sheet._crew = crew
	sheet._worth = worth
	return sheet

func _ready() -> void:
	size = Vector2i(COLUMN.x * Tuning.MAX_PLAYERS, COLUMN.y)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	msaa_2d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_ONCE
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = WIDE * COLUMN.y / COLUMN.x
	camera.position.z = 3.0
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("fff0dc")
	camera.environment.ambient_light_energy = 0.75
	add_child(camera)
	var lamp := DirectionalLight3D.new()
	lamp.rotation = Vector3(-0.7, 0.6, 0.0)
	add_child(lamp)
	for thief in _crew:
		_pose(thief.slot, thief.hat)
	var text := Control.new()
	text.material = StretchType.material()
	text.draw.connect(_write.bind(text))
	add_child(text)
	RenderingServer.frame_post_draw.connect(_develop, CONNECT_ONE_SHOT)

func _pose(slot: int, hat: int) -> void:
	var head := ThiefHead.make(ThiefView.HATS[hat % ThiefView.HATS.size()])
	var pose := FACES[slot % FACES.size()]
	head.position = Vector3((slot - (Tuning.MAX_PLAYERS - 1) / 2.0) * WIDE, NECK, 0.0)
	head.rotation = Vector3(0.0, pose.w, pose.z)
	head.scale = Vector3.ONE * minf(1.0, TALLEST / (BodyStretch.HEAD + head.hat_height))
	head.face.express(pose.x, pose.y)
	add_child(head)

func _write(on: Control) -> void:
	var ink := StretchStyle.new()
	ink.fill = INK
	ink.edge_width = 0.0
	for i in _crew.size():
		var middle := (_crew[i].slot + 0.5) * COLUMN.x
		_line(on, tr("POSTER_WANTED"), Vector2(middle, 82.0), TITLE, ink)
		_line(on, _crew[i].name, Vector2(middle, 362.0), NAME, ink)
		_line(on, "%s %s" % [tr("POSTER_REWARD"), UiText.money(_worth[i])], Vector2(middle, 409.0), REWARD, ink)

## Kâğıda sığmayan yazı küçülür.
func _line(on: Control, text: String, at: Vector2, tall: float, ink: StretchStyle) -> void:
	text = StretchType.upper(text)
	var room := COLUMN.x * 0.84
	StretchType.draw_centered(on, text, at, tall * minf(1.0, room / StretchType.width(text, tall, ink)), ink)

func _develop() -> void:
	var picture := get_texture().get_image()
	if picture and not picture.is_empty():
		picture.generate_mipmaps()
		printed.emit(ImageTexture.create_from_image(picture))
	queue_free()
