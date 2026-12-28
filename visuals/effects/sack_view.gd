class_name SackView
extends CanvasLayer
## Sahibin yakaladığı oyuncunun kendi ekranı: gördüğü donar, kafasına çuval iner, sallana sallana taşınır; çuval
## kalkınca zindandadır. Oyun onu yakalandığı anda taşır, çuval bu sıçramayı örter.

const DROP := 0.20    # sn, çuval inerken
const CARRY := 0.95   # sn, içindeyken
const LIFT := 0.45    # sn, kalkarken
const OUT := 0.16     # ağzın ekranın dışında kalan payı

var _paint := ShaderMaterial.new()
var _frame := ColorRect.new()
var _age := INF

func _ready() -> void:
	layer = -1
	_paint.shader = preload("sack_view.gdshader")
	_frame.material = _paint
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	hide()
	set_process(false)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _age = INF)

func pull_over() -> void:
	_age = 0.0
	set_process(true)
	# Ekransız makinede okunacak görüntü yoktur.
	if DisplayServer.get_name() != "headless":
		_paint.set_shader_parameter(&"last", ImageTexture.create_from_image(get_viewport().get_texture().get_image()))

## Shader'ı derletmek için bir kez, ağzı yukarıdayken çizilir.
func rehearse() -> void:
	_paint.set_shader_parameter(&"rim", -OUT)
	show()

func _process(delta: float) -> void:
	_age += delta
	visible = _age < DROP + CARRY + LIFT
	if not visible:
		_paint.set_shader_parameter(&"last", null)
		set_process(false)
		return
	var rim := ease(_age / DROP, 2.0)
	if _age > DROP + CARRY:
		rim = 1.0 - ease((_age - DROP - CARRY) / LIFT, 1.8)
	_paint.set_shader_parameter(&"rim", lerpf(-OUT, 1.0 + OUT, clampf(rim, 0.0, 1.0)))
	_paint.set_shader_parameter(&"frozen", _age < DROP)
	_paint.set_shader_parameter(&"age", _age)
	_paint.set_shader_parameter(&"sway", Controls.head_bob_scale)
	_paint.set_shader_parameter(&"aspect", _frame.size.x / maxf(_frame.size.y, 1.0))
