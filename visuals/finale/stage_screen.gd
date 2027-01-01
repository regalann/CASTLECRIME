class_name StageScreen
extends CanvasLayer
## Oyundan ayrı, küçük bir dünyada geçen sahneyi (`FinaleStage`) ekrana serer. Sahne varken `visible` açıktır.

const SCREENS := &"stage_screen"   # görüntü kalitesi değişince aranan grup

var stage: FinaleStage

var _view := TextureRect.new()
var _port: SubViewport

func _ready() -> void:
	add_to_group(SCREENS)
	_view.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_view)
	hide()
	get_viewport().size_changed.connect(_fit)

func open(new_stage: FinaleStage, layout: LevelLayout, theme: CastleTheme, crew: Array[FinaleStage.Actor]) -> void:
	close()
	stage = new_stage
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	_port.add_child(stage)
	stage.cue.connect(_on_cue)
	stage.setup(layout, theme, crew)
	stage.camera.make_current()
	# Haber bir sayaçtan geldiyse yerler ve kemikler bu karede kendiliğinden ekran kartına gitmez: kamera sıfır
	# noktasında, gövdeler görünmez kalırdı.
	for skeleton: Skeleton3D in stage.find_children("*", "Skeleton3D", true, false):
		skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	stage.propagate_call(&"force_update_transform")
	match_quality()
	_fit()
	_view.texture = _port.get_texture()
	show()

func close() -> void:
	if stage == null:
		return
	_view.texture = null
	_port.process_mode = Node.PROCESS_MODE_DISABLED   # şato bu karede silinebilir, içine bir daha bakmasın
	_port.queue_free()
	_port = null
	stage = null
	hide()
	get_viewport().disable_3d = false

func _on_cue(_what: StringName) -> void:
	pass

func _fit() -> void:
	if stage:
		for port in _ports():
			port.size = Vector2i(get_window().size)

func _ports() -> Array[SubViewport]:
	return [_port]

## Görüntü kalitesi sahnede de geçer; sahne sürerken değişirse şatonun havası burayı çağırır.
func match_quality() -> void:
	if stage == null:
		return
	var main := get_viewport()
	for port in _ports():
		port.msaa_3d = main.msaa_3d
		port.scaling_3d_scale = main.scaling_3d_scale
		port.mesh_lod_threshold = main.mesh_lod_threshold
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	if atmosphere:
		CastleAtmosphere.tune(stage.air, atmosphere.quality)
