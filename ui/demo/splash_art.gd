extends Node
## Oyun açılırken görünen resmi (ui/splash.png) çizip kaydeder: ana menünün kelimeleri gelmeden önceki hâli.
## Menünün duvarı, rafı ya da oyunun adı değişince ui_demo sahnesinde P'ye basıp yeniden çiz.

const PATH := "res://ui/splash.png"
const SIZE := Vector2i(1920, 1080)


func _ready() -> void:
	var port := SubViewport.new()
	port.size = SIZE
	port.msaa_2d = Viewport.MSAA_8X
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(port)
	var menu := MainMenu.new()
	port.add_child(menu)
	menu.show()
	menu.asleep = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := port.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png(PATH)
	queue_free()
