class_name PeekView
extends CanvasLayer
## Saklanan oyuncunun kendi ekranında, saklandığı yerin içi: sandığın ağzı, yatağın altı, dolap, perde.
## Yalnızca bu makinedeki oyuncu saklanınca görünür; arayüzün altında, oyunun üstünde durur.

## Shader'daki sıra; tabloda olmayan saklanma yeri dolap gibi görünür.
const PLACES: Dictionary[StringName, int] = { &"chest": 0, &"bed": 1, &"wardrobe": 2, &"curtain": 3 }
const SLIDE_TIME := 0.3   # sn

var _frame := ColorRect.new()
var _paint := ShaderMaterial.new()
var _open := 0.0
var _inside := false

func _ready() -> void:
	layer = -1
	_paint.shader = preload("peek_view.gdshader")
	_paint.set_shader_parameter(&"open", 0.0)
	_frame.material = _paint
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	hide()
	EventBus.hide_entered.connect(_on_entered)
	EventBus.hide_exited.connect(func(_spot: int, peer_id: int) -> void:
		if peer_id == Net.my_id():
			_inside = false)
	# Yeni gün veya oyundan çıkış: kimse saklı değildir.
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _inside = false)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _inside = false)

## Shader'ı derletmek için boş hâliyle bir kez çizilir; ilk saklanışta oyun takılmasın.
func rehearse() -> void:
	set_process(false)
	show()

## Şu an çizilen yer; sayılar PLACES'tedir.
func place() -> int:
	return _paint.get_shader_parameter(&"place")

func _on_entered(spot_id: int, peer_id: int) -> void:
	if peer_id != Net.my_id():
		return
	_inside = true
	_paint.set_shader_parameter(&"place", PLACES[&"wardrobe"])
	for marker: Node in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE]):
		if marker.get(&"id") == spot_id:
			_paint.set_shader_parameter(&"place", PLACES.get(marker.get(&"tag"), PLACES[&"wardrobe"]))

func _process(delta: float) -> void:
	_open = move_toward(_open, float(_inside), delta / SLIDE_TIME)
	visible = _open > 0.0
	if visible:
		_paint.set_shader_parameter(&"open", smoothstep(0.0, 1.0, _open))
		_paint.set_shader_parameter(&"aspect", _frame.size.x / maxf(_frame.size.y, 1.0))
