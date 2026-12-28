class_name DizzyView
extends CanvasLayer
## Kafasına eşya gelen oyuncunun kendi ekranı: çift görme, kararan kenarlar, önünde dönen yıldızlar.
## Ötekiler aynı anda onun başında dönen yıldızları görür (`dizzy_stars.gd`).

const FADE := 0.45     # sn, ayılırken

var _paint := ShaderMaterial.new()
var _frame := ColorRect.new()
var _left := 0.0

func _ready() -> void:
	layer = -1
	_paint.shader = preload("dizzy_view.gdshader")
	_frame.material = _paint
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	hide()
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _left = 0.0)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _left = 0.0)

func daze(time: float) -> void:
	_left = maxf(_left, time)

## Shader'ı derletmek için bir kez, etkisiz çizilir.
func rehearse() -> void:
	set_process(false)
	_paint.set_shader_parameter(&"amount", 0.0)
	show()

func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	visible = _left > 0.0
	if visible:
		_paint.set_shader_parameter(&"amount", smoothstep(0.0, FADE, _left))
		_paint.set_shader_parameter(&"aspect", _frame.size.x / maxf(_frame.size.y, 1.0))
