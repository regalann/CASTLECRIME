extends Node
## Oyun açılırken görünen resmi (ui/splash.png) çizip kaydeder: ana menünün kelimeleri gelmeden önceki hâli.
## Menünün duvarı, rafı ya da oyunun adı değişince ui_demo sahnesinde P'ye basıp yeniden çiz.

const PATH := "res://ui/splash.png"
const SIZE := Vector2i(1920, 1080)
const CANDLE := Vector2(960, 1080 - MenuScreen.FLOOR + 6)


func _ready() -> void:
	var port := SubViewport.new()
	port.size = SIZE
	port.msaa_2d = Viewport.MSAA_8X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var menu := MainMenu.new()
	port.add_child(menu)
	menu.show()
	menu.set_process(false)
	for part: Control in [menu.name_edit, menu.address_edit, menu.language, menu.menu]:
		part.hide()
	menu.backdrop.per_metre = 0.0   # rakamlar dile göre yazılır
	menu.backdrop.light = CANDLE - Vector2(0, 90)
	var candle := Control.new()
	candle.draw.connect(func() -> void:
		var ink := Ink.new(4.0)
		Candle.draw(ink, CANDLE, 52.0, 26.0, 0.0)
		ink.flush(candle))
	menu.add_child(candle)
	await get_tree().create_timer(1.2).timeout   # ışık mumun yanına gelsin; adın harfleri daha kıpırdamadı
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(PATH)
	queue_free()
