class_name NightEvents
extends Node
## Gecenin sürprizini her makinede haber verir: uyarısını gösterir, ışıkları söndürüp yakar (`power_changed`).
## Zamanı `heist_time_changed`den okur; soygun sürerken katılan da doğru hâli bulur. Canlıları ai/ doğurur.

const TOLD: Dictionary[StringName, StringName] = {
	NightRules.GUEST: &"TOAST_GUEST",
	NightRules.KITTENS: &"TOAST_KITTENS",
}
const TOAST_LIGHTS_OUT := &"TOAST_LIGHTS_OUT"
const TOAST_LIGHTS_BACK := &"TOAST_LIGHTS_BACK"

var _night_seed := 0
var _day := 0
var _in_heist := false
var _told := false
var _dark := false


func _ready() -> void:
	EventBus.night_rolled.connect(func(night_seed: int) -> void: _night_seed = night_seed)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.heist_time_changed.connect(_on_heist_time_changed)


## Odadan çıkılırken karanlık, menüye ve sonraki odaya kalmasın.
func _exit_tree() -> void:
	_set_dark(false)


func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_in_heist = phase == EventBus.Phase.HEIST
	_day = day
	_told = false
	_set_dark(false)


func _on_heist_time_changed(seconds_left: int) -> void:
	if not _in_heist:
		return
	var elapsed := DayRules.heist_time(_day) - seconds_left
	if not _told and elapsed >= CastleTuning.NIGHT_TOLD_AT:
		_told = true
		var key: StringName = TOLD.get(NightRules.surprise(_night_seed, _day), &"")
		if key:
			EventBus.own_toast_requested.emit(key)
	var dark := NightRules.is_dark(_night_seed, _day, elapsed)
	if dark != _dark:
		_set_dark(dark)
		EventBus.own_toast_requested.emit(TOAST_LIGHTS_OUT if dark else TOAST_LIGHTS_BACK)


func _set_dark(dark: bool) -> void:
	if dark != _dark:
		_dark = dark
		EventBus.power_changed.emit(not dark)
