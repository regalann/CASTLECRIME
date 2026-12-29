extends Node
## Oyunun simgesini çizip kaydeder: ui/icon.png pencere için, ui/icon.ico Windows'un dosya listesi ve görev çubuğu için.
## Büyüklerde surdan bakan bir hırsız; 16 ve 32 pikselde ayrıntı kaybolduğu için yalnızca kafası.
## Değiştirince ui_demo sahnesinde soygundayken P'ye basıp yeniden çiz.

const PNG := "res://ui/icon.png"
const ICO := "res://ui/icon.ico"
const SIZES: Array[int] = [16, 32, 48, 64, 128, 256]
const HEAD_ONLY := 32      # piksel; bu boya kadar yalnızca kafa
const FINE := 8            # kaç kat büyük çizilip küçültüleceği
const STONE := Color("8d87ab")
const STONE_DARK := Color("67618a")


func _ready() -> void:
	var images: Array[PackedByteArray] = []
	for size in SIZES:
		var image := await _paint(size)
		images.append(image.save_png_to_buffer())
		if size == SIZES[-1]:
			image.save_png(PNG)
	_write_ico(images)
	queue_free()


func _paint(size: int) -> Image:
	var fine := FINE if size < 256 else 4
	var port := SubViewport.new()
	port.size = Vector2i.ONE * size * fine
	port.transparent_bg = true
	port.msaa_2d = Viewport.MSAA_8X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var canvas := Control.new()
	canvas.material = StretchType.material()
	canvas.draw.connect(func() -> void:
		if size <= HEAD_ONLY:
			_draw_head(canvas, size * fine / 16.0)
		else:
			_draw_peeker(canvas, size * fine / 256.0))
	port.add_child(canvas)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(size, size, Image.INTERPOLATE_TRILINEAR if fine > 4 else Image.INTERPOLATE_LANCZOS)
	port.queue_free()
	return image


## 16'lık ızgaraya çizilir ki 16 pikselde kenarlar bulanmasın.
func _draw_head(on: Control, k: float) -> void:
	var ink := Ink.new(1.0 * k)
	var at := Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO)
	ink.shape(at * PackedVector2Array([Vector2(3, 10), Vector2(13, 10), Vector2(13, 13), Vector2(11, 15), Vector2(5, 15), Vector2(3, 13)]), UiPalette.SKIN)
	ink.shape(at * PackedVector2Array([Vector2(3, 5), Vector2(3, 3), Vector2(5, 1), Vector2(11, 1), Vector2(13, 3), Vector2(13, 5)]), UiPalette.CREW[0])
	ink.box(at * Rect2(3, 2, 10, 1), UiPalette.CREAM, 0.0, false)
	ink.box(at * Rect2(2, 7, 12, 4), UiPalette.INK)
	ink.box(at * Rect2(2, 5, 12, 2), UiPalette.CREAM)
	for x: float in [4.0, 9.0]:
		ink.box(at * Rect2(x, 7, 3, 4), UiPalette.WHITE, 0.0, false)
		ink.box(at * Rect2(x + 1.0, 8, 1, 2), UiPalette.INK, 0.0, false)
	ink.box(at * Rect2(7, 11, 2, 2), UiPalette.SKIN_DARK, 0.0, false)
	ink.flush(on)


## 256'lık ızgara: bereli hırsız surun üstünden bakar, burnu ve elleri surdan sarkar.
func _draw_peeker(on: Control, k: float) -> void:
	var ink := Ink.new(7.0 * k)
	var at := Transform2D(0.0, Vector2(k, k), 0.0, Vector2.ZERO)
	for side: float in [-1.0, 1.0]:
		ink.disc(at * Vector2(128 + side * 88, 150), Vector2(14, 22) * k, UiPalette.SKIN, 6)
	ink.box(at * Rect2(44, 84, 168, 130), UiPalette.SKIN, 20 * k)
	# Bere: kazak gibi çizgili
	ink.shape(at * PackedVector2Array([Vector2(46, 92), Vector2(50, 58), Vector2(76, 26), Vector2(108, 12), Vector2(148, 12),
		Vector2(180, 26), Vector2(206, 58), Vector2(210, 92)]), UiPalette.CREW[0])
	ink.shape(at * PackedVector2Array([Vector2(56, 50), Vector2(76, 26), Vector2(180, 26), Vector2(200, 50)]), UiPalette.CREAM, false)
	ink.box(at * Rect2(34, 76, 188, 32), UiPalette.CREAM, 9 * k)
	# Maske ve yana bakan gözler
	ink.box(at * Rect2(42, 112, 172, 62), UiPalette.INK, 0.0, false)
	for x: float in [88.0, 168.0]:
		ink.disc(at * Vector2(x, 143), Vector2(31, 32) * k, UiPalette.WHITE, 8, false)
		ink.disc(at * Vector2(x + 11, 145), Vector2(14, 18) * k, UiPalette.INK, 6, false)
	ink.flush(on)
	# Sur: iki yanda mazgal dişi
	ink.box(at * Rect2(12, 210, 232, 36), STONE)
	for x: float in [12.0, 204.0]:
		ink.box(at * Rect2(x, 176, 40, 70), STONE)
	ink.flush(on)
	for top: Rect2 in [Rect2(12, 176, 40, 9), Rect2(204, 176, 40, 9), Rect2(52, 210, 152, 8)]:
		ink.box(at * top, STONE.lightened(0.3), 0.0, false)
	for brick: Rect2 in [Rect2(12, 206, 26, 13), Rect2(218, 198, 26, 13), Rect2(150, 230, 40, 16), Rect2(52, 230, 30, 16)]:
		ink.box(at * brick, STONE_DARK, 0.0, false)
	ink.flush(on)
	# Burun ve parmaklar surun önünde
	ink.disc(at * Vector2(128, 192), Vector2(19, 26) * k, UiPalette.SKIN_DARK, 8)
	ink.flush(on)
	for side: float in [-1.0, 1.0]:
		for finger in 3:
			ink.box(at * Rect2(128 + side * 50 - 25 + finger * 18, 192, 14, 34), UiPalette.CHARCOAL.lightened(0.12), 6 * k)
			ink.flush(on)


## Windows simge dosyası: önce dizin, sonra her boyun PNG'si.
func _write_ico(images: Array[PackedByteArray]) -> void:
	var file := FileAccess.open(ICO, FileAccess.WRITE)
	for value in [0, 1, images.size()]:
		file.store_16(value)
	var offset := 6 + 16 * images.size()
	for i in images.size():
		file.store_8(SIZES[i] % 256)   # 256 sıfır yazılır
		file.store_8(SIZES[i] % 256)
		file.store_16(0)
		file.store_16(1)
		file.store_16(32)
		file.store_32(images[i].size())
		file.store_32(offset)
		offset += images[i].size()
	for image in images:
		file.store_buffer(image)
