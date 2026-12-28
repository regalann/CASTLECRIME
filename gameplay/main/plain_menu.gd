class_name PlainMenu
extends CanvasLayer
## Geçici, süssüz menü: oda kur, katıl, hazır ol, başlat. Arayüz masasının UiRoot'u gelince silinir.
## UiRoot ile aynı üç şeyi sunar: menu_open, menu_open_changed ve voice.

signal menu_open_changed(open: bool)

const PHASES: Array[String] = ["lobi", "soygun", "sonuç", "oyun bitti", "zafer"]

var menu_open := true
var voice: VoiceChat

var _phase := EventBus.Phase.LOBBY
var _day := 1
var _seconds := 0
var _meter := 0.0
var _loot := Vector2i.ZERO

@onready var _panel: Control = $Panel
@onready var _name: LineEdit = $Panel/Box/Name
@onready var _address: LineEdit = $Panel/Box/Address
@onready var _offline: Control = $Panel/Box/Offline
@onready var _online: Control = $Panel/Box/Online
@onready var _message: Label = $Panel/Box/Message
@onready var _status: Label = $Status

func _ready() -> void:
	$Panel/Box/Offline/Host.pressed.connect(func() -> void: _report(Net.host(_name.text)))
	$Panel/Box/Offline/Join.pressed.connect(func() -> void:
		_message.text = "Bağlanılıyor..."
		_report(Net.join(_address.text, _name.text)))
	$Panel/Box/Online/Resume.pressed.connect(_set_open.bind(false))
	$Panel/Box/Online/Leave.pressed.connect(Net.leave)
	EventBus.session_started.connect(_on_session_changed.bind(""))
	EventBus.session_ended.connect(func(reason: StringName) -> void: _on_session_changed(reason))
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, day: int) -> void:
		_phase = phase
		_day = day)
	EventBus.heist_time_changed.connect(func(seconds: int) -> void: _seconds = seconds)
	EventBus.noise_meter_changed.connect(func(value: float) -> void: _meter = value)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void: _loot = Vector2i(total, quota))
	_on_session_changed("")

func _unhandled_input(event: InputEvent) -> void:
	if not Net.is_online():
		return
	if event.is_action_pressed(Controls.PAUSE):
		_set_open(not menu_open)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ENTER:
		_advance()

## Lobide Enter "hazırım" demektir; herkes hazırsa host'un Enter'ı evreyi ilerletir.
func _advance() -> void:
	var me: NetPlayer = Net.players[Net.my_id()]
	if _phase == EventBus.Phase.LOBBY and not (Net.is_host() and me.ready and Net.everyone_ready()):
		Net.set_ready(not me.ready)
	elif Net.is_host() and _phase != EventBus.Phase.HEIST:
		EventBus.phase_advance_requested.emit()

func _process(_delta: float) -> void:
	_status.visible = Net.is_online()
	if not _status.visible:
		return
	var lines: Array[String] = ["%d. gün · %s · kalan %d sn" % [_day, PHASES[_phase], _seconds],
			"Ganimet %d / %d · Gürültü %d" % [_loot.x, _loot.y, roundi(_meter)]]
	for id: int in Net.players:
		var player := Net.players[id]
		lines.append("%s%s  %.2f m" % [player.name, " (hazır)" if player.ready else "", Net.height_of(id)])
	if _phase != EventBus.Phase.HEIST:
		lines.append("Enter: hazırım, herkes hazırsa host başlatır")
	_status.text = "\n".join(lines)

func _on_session_changed(reason: StringName) -> void:
	for part: Control in [_name, _address, _offline]:
		part.visible = not Net.is_online()
	_online.visible = Net.is_online()
	_message.text = reason
	_set_open(not Net.is_online())

func _report(error: Error) -> void:
	if error != OK:
		_message.text = error_string(error)

func _set_open(open: bool) -> void:
	_panel.visible = open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED
	if menu_open != open:
		menu_open = open
		menu_open_changed.emit(open)
