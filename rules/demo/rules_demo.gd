extends Control
## Diğer masalar hazır olmadan kuralları denemek için geliştirici ekranı. Godot'da bu sahneyi açıp F6'ya bas.
## Oyuncu bunu görmez; bu yüzden yazıları çeviri anahtarı kullanmaz. Kaydı oyununkinden ayrıdır.

var _info := Label.new()
var _bar := ProgressBar.new()
var _toast := Label.new()
var _phase := ""
var _loot := ""
var _time := ""
var _next_item := 1


func _ready() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	_bar.max_value = Tuning.METER_MAX
	for node: Control in [_info, _bar, _toast]:
		box.add_child(node)
	_button(box, "Başla / devam (host)", EventBus.phase_advance_requested.emit)
	_button(box, "Arabaya 150'lik eşya koy", _secure)
	_button(box, "Eşya düşür (gürültü 25)", _noise.bind(25.0, EventBus.NoiseKind.ITEM))
	_button(box, "Bir saniye bağır", _noise.bind(Tuning.VOICE_SHOUT, EventBus.NoiseKind.VOICE))
	_button(box, "Sahip uyumaya döndü", EventBus.owner_state_changed.emit.bind(EventBus.OwnerState.SLEEPING))
	_button(box, "Yakalan", EventBus.player_caught.emit.bind(1))

	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.loot_total_changed.connect(_on_loot_total_changed)
	EventBus.heist_time_changed.connect(_on_heist_time_changed)
	EventBus.noise_meter_changed.connect(_bar.set_value)
	EventBus.toast_requested.connect(func(key: StringName) -> void: _toast.text = "Uyarı: " + key)

	var director := GameDirector.new()
	director.save_path = "user://rules_demo_save.json"
	add_child(director)


func _button(box: Container, text: String, action: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.pressed.connect(action)
	box.add_child(b)


func _secure() -> void:
	EventBus.item_secured.emit(_next_item, 150)
	_next_item += 1


func _noise(loudness: float, kind: EventBus.NoiseKind) -> void:
	EventBus.noise_made.emit(Vector3.ZERO, loudness, kind, 1)


func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_phase = "%d. gün, %s" % [day, EventBus.Phase.keys()[phase]]
	_time = ""
	_refresh()


func _on_loot_total_changed(total: int, quota: int) -> void:
	_loot = "%d / %d" % [total, quota]
	_refresh()


func _on_heist_time_changed(seconds: int) -> void:
	_time = "%02d:%02d" % [seconds / 60, seconds % 60]
	_refresh()


func _refresh() -> void:
	_info.text = "%s   Ganimet: %s   %s" % [_phase, _loot, _time]
