extends Node3D
## Bütün arayüzü oyunun gerisi olmadan dener. F6 ile aç; tuşlar ekranda yazar.
## Diğer masaların yayacağı sinyalleri burası taklit eder.

const HELP := """1/2 gürültü -/+   3 sahip uyanır   4 sahip kovalar   5 uyumaya döner   B sersemler   6 çan (gürültü örtülür)
7 para   8 süreyi atla   9 zindan   0 saklan   H arkadaş bul   J boy ver/bırak   T konuş   G tutul   E nişan   R basılı tut   I eşya   D dev ve cüceler   N sonraki evre   M emote çarkı   U üs (E, 7, M, N orada da; K kâğıt masası)   P açılış resmini ve simgeyi çizer"""

## E tuşunun sırayla gösterdiği nişanlar: eylem, konu, değer, engel, gereken boy.
const TARGETS := [
	[&"ACTION_TAKE", &"ITEM_CROWN", 250, &"", 0.0],
	[&"ACTION_TAKE", &"ITEM_CROWN", 250, &"BLOCK_TOO_HIGH", 2.25],
	[&"ACTION_TAKE", &"ITEM_CROWN", 900, &"BLOCK_TOO_HIGH", 5.80],
	[&"ACTION_HIDE", &"HIDE_CHEST", 0, &"BLOCK_TOO_TALL", 1.30],
	[&"ACTION_FREE", &"CELL_DOOR", 0, &"", 0.0],
	[&"ACTION_TAKE", &"ITEM_GLOBE", 60, &"BLOCK_POCKETS_FULL", 0.0],
	[&"ACTION_END_DAY", &"VAN_DOOR", 0, &"BLOCK_QUOTA_LEFT", 0.0],
	[&"ACTION_END_DAY", &"VAN_DOOR", 0, &"", 0.0],
	[&"", &"", 0, &"", 0.0],
]
## Üste E tuşunun sırayla gösterdiği duraklar.
const STOPS := [
	[&"ACTION_BUY", &"UPGRADE_FELT_SOLES", 900, &"", 0.0],
	[&"ACTION_BUY", &"UPGRADE_CARRY_STRAP", 1200, &"BLOCK_TOO_EXPENSIVE", 0.0],
	[&"ACTION_PACK", &"ITEM_MILK", 40, &"", 0.0],
	[&"ACTION_CHOOSE_CASTLE", &"CASTLE_CAT_CASTLE", 0, &"", 0.0],
	[&"ACTION_DEPART", &"VAN_DOOR", 0, &"", 0.0],
	[&"", &"", 0, &"", 0.0],
]
## I tuşunun sırayla taşıdıkları: beş cep, eldeki büyük eşya, seçili olan.
const LOADS := [
	[[&"ITEM_CROWN", &"", &"", &"", &"", &""], 0],
	[[&"ITEM_CROWN", &"ITEM_MILK", &"ITEM_NECKLACE", &"ITEM_GOBLET_GOLD", &"", &""], 1],
	[[&"ITEM_CROWN", &"ITEM_MILK", &"ITEM_NECKLACE", &"ITEM_GOBLET_GOLD", &"ITEM_CANDELABRA_SILVER", &"ITEM_GLOBE"], 5],
	[[&"", &"", &"", &"", &"", &""], 0],
]

var _ui := UiRoot.new()
var _help := Label.new()

var _phase := EventBus.Phase.LOBBY
var _day := 1
var _noise := 12.0
var _seconds := Tuning.HEIST_TIME
var _total := 0
var _heights: Array[float] = [1.85, 2.35, 1.35, 1.85, 1.85]
var _giving := false
var _flags: Dictionary[StringName, bool] = {}
var _target := -1
var _load := -1
var _giant := 0
var _hold := 0.0
var _emote := -2     # -2: çark kapalı
var _money := 640
var _cards := CardTable.new()


func _ready() -> void:
	_build_room()
	_ui.session = FakeSession.new()
	_ui.captures_mouse = false
	add_child(_ui.session)
	add_child(_cards)
	_ui.quit_requested.connect(get_tree().quit)
	add_child(_ui)
	_help.text = HELP
	_help.position = Vector2(16, 16)
	_help.add_theme_font_size_override(&"font_size", 13)
	add_child(_help)
	_ui.session.started.connect(_enter.bind(EventBus.Phase.LOBBY))
	EventBus.phase_advance_requested.connect(_advance)


## Göstergelerin arkasında gerçek bir oda ve hırsızlar dursun.
func _build_room() -> void:
	add_child(preload("res://levels/small_room.tscn").instantiate())
	var camera := Camera3D.new()
	camera.position = Vector3(1.2, 1.7, 5.4)
	camera.fov = Tuning.CAMERA_FOV
	add_child(camera)
	camera.look_at(Vector3(4.2, 1.35, 1.0))
	for at: Vector3 in [Vector3(4.6, 2.3, 1.4), Vector3(1.6, 2.4, 3.6)]:
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = Color("ffb766")
		light.light_energy = 2.2
		light.omni_range = 7.0
		add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("171327")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("6a6fa8")
	world.environment.ambient_light_energy = 0.5
	add_child(world)
	for i in 2:
		var thief := (load("res://assets/characters/thief.glb") as PackedScene).instantiate() as Node3D
		thief.position = Vector3(3.6 + i * 1.3, 0.0, 1.9 - i * 0.7)
		thief.rotation.y = -0.6
		add_child(thief)
		BodyStretch.apply(thief.find_children("*", "Skeleton3D")[0] as Skeleton3D, _heights[i + 1])


func _process(delta: float) -> void:
	_help.visible = (_phase == EventBus.Phase.HEIST or _ui.hideout) and _ui.session.is_active()
	if _phase != EventBus.Phase.HEIST:
		return
	var before := ceili(_seconds)
	_seconds = maxf(_seconds - delta, 0.0)
	if ceili(_seconds) != before:
		EventBus.heist_time_changed.emit(ceili(_seconds))
	if _giving:
		var moved := HeightRules.transfer(_heights[0], _heights[1], Tuning.TRANSFER_RATE * delta)
		if is_equal_approx(moved[0], _heights[0]):
			_stop_giving(EventBus.HeightStop.GIVER_AT_MIN)
		_heights[0] = moved[0]
		_heights[1] = moved[1]
		EventBus.height_changed.emit(1, moved[0])
		EventBus.height_changed.emit(2, moved[1])


func _enter(phase: EventBus.Phase) -> void:
	_phase = phase
	if phase == EventBus.Phase.LOBBY:
		_heights = [1.85, 1.85, 1.85, 1.85, 1.85]
		_total = 0
		_seconds = Tuning.HEIST_TIME
	_noise = 12.0
	EventBus.phase_changed.emit(phase, _day)
	EventBus.loot_total_changed.emit(_total, DayRules.quota(_day))
	match phase:
		EventBus.Phase.RESULTS, EventBus.Phase.VICTORY:
			_money += _total - DayRules.quota(_day)
		EventBus.Phase.GAME_OVER:
			_money -= int(_money * HideoutCatalog.BAIL_SHARE)
	_tell_hideout()
	for i in _heights.size():
		EventBus.height_changed.emit(i + 1, _heights[i])
	EventBus.noise_meter_changed.emit(_noise)
	EventBus.heist_time_changed.emit(ceili(_seconds))


func _tell_hideout() -> void:
	EventBus.hideout_changed.emit({ "money": _money, "upgrades": { &"felt_soles": 1, &"carry_strap": 1 }, "tools": [&"milk"], "castle": _day, "open": _day })


func _hideout_key(key: Key) -> void:
	match key:
		KEY_E:
			_target = (_target + 1) % STOPS.size()
			EventBus.interact_target_changed.emit.callv(STOPS[_target])
		KEY_7:
			_money += 320 if _money < 2000 else -900
			_tell_hideout()
		KEY_K:
			_ui.hud.cards.table = _cards
			_cards.ask(&"stand" if _ui.hud.at_table() else &"sit", 0)
		KEY_M, KEY_J, KEY_H, KEY_T:
			_heist_key(key)
		KEY_N:
			_advance()


func _advance() -> void:
	match _phase:
		EventBus.Phase.LOBBY:
			_enter(EventBus.Phase.TRAVEL if _ui.hideout else EventBus.Phase.HEIST)
		EventBus.Phase.TRAVEL:
			_enter(EventBus.Phase.HEIST)
		EventBus.Phase.HEIST:
			if _total < DayRules.quota(_day):
				_enter(EventBus.Phase.GAME_OVER)
			else:
				_enter(EventBus.Phase.VICTORY if Castles.is_last_day(_day) else EventBus.Phase.RESULTS)
		EventBus.Phase.RESULTS:
			_day += 1
			_enter(EventBus.Phase.LOBBY)
		_:
			_day = _day if _phase == EventBus.Phase.GAME_OVER else 1
			_enter(EventBus.Phase.LOBBY)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed():
		return
	var key := (event as InputEventKey).keycode
	if _phase == EventBus.Phase.HEIST:
		_heist_key(key)
	elif _phase == EventBus.Phase.TRAVEL:
		_advance()
	elif _phase == EventBus.Phase.LOBBY and _ui.hideout:
		_hideout_key(key)


func _heist_key(key: Key) -> void:
	match key:
		KEY_1:
			_set_noise(_noise - 10.0)
		KEY_2:
			_set_noise(_noise + 10.0)
			if _noise >= Tuning.METER_MAX:
				EventBus.toast_requested.emit(&"TOAST_OWNER_AWAKE")
		KEY_3:
			EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
		KEY_4:
			EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
		KEY_5:
			_set_noise(0.0)
			EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
			EventBus.toast_requested.emit(&"TOAST_OWNER_ASLEEP")
		KEY_B:
			EventBus.owner_dazed.emit(CreatureTuning.OWNER_DAZE_TIME)
			EventBus.owner_state_changed.emit(EventBus.OwnerState.SEARCHING)
		KEY_6:
			EventBus.noise_mask_changed.emit(_flip(&"mask"))
		KEY_7:
			var was := _total
			_total += 90 * _day
			EventBus.loot_total_changed.emit(_total, DayRules.quota(_day))
			if was < DayRules.quota(_day) and _total >= DayRules.quota(_day):
				EventBus.toast_requested.emit(&"TOAST_QUOTA_REACHED")
		KEY_8:
			_seconds = 65.0
		KEY_9:
			if _flip(&"caught"):
				EventBus.player_caught.emit(4)
			else:
				EventBus.player_freed.emit(4)
		KEY_0:
			if _flip(&"hidden"):
				EventBus.hide_entered.emit(0, 3)
			else:
				EventBus.hide_exited.emit(0, 3)
		KEY_H:
			EventBus.height_target_changed.emit(2 if _flip(&"target") else 0)
		KEY_J:
			if _giving:
				_stop_giving(EventBus.HeightStop.RELEASED)
			else:
				_giving = true
				EventBus.height_flow_started.emit(1, 2)
		KEY_T:
			var talking := _flip(&"talking")
			EventBus.talking_changed.emit(2, talking)
			EventBus.talking_changed.emit(3, talking)
		KEY_G:
			if _flip(&"grabbed"):
				EventBus.player_grabbed.emit(1, 0)
			else:
				EventBus.player_released.emit(1)
		KEY_E:
			_target = (_target + 1) % TARGETS.size()
			EventBus.interact_target_changed.emit.callv(TARGETS[_target])
		KEY_R:
			_hold = 0.0 if _hold >= 1.0 else _hold + 0.2
			EventBus.interact_progress_changed.emit(_hold)
		KEY_I:
			_load = (_load + 1) % LOADS.size()
			var items: Array[StringName] = []
			items.assign(LOADS[_load][0])
			EventBus.inventory_changed.emit(1, items, LOADS[_load][1])
		KEY_U:
			_target = -1
			_ui.hideout = true
			_enter(EventBus.Phase.LOBBY)
		KEY_M:
			# Sırayla: boş çark, sekiz dilim, kapalı
			_emote = _emote + 1 if _emote < Emotes.ALL.size() - 1 else -2
			EventBus.emote_wheel_changed.emit(_emote > -2, maxi(_emote, -1))
		KEY_P:
			add_child(preload("splash_art.gd").new())
			add_child(preload("icon_art.gd").new())
		KEY_D:
			# Sırayla: arkadaşın dev, sen dev, herkes normal
			_giant = (_giant + 1) % 3
			_heights.fill(Tuning.HEIGHT_BASE if _giant == 0 else Tuning.HEIGHT_MIN)
			if _giant > 0:
				_heights[2 - _giant] = Tuning.HEIGHT_MAX
			for i in _heights.size():
				EventBus.height_changed.emit(i + 1, _heights[i])
		KEY_N:
			_advance()


func _set_noise(value: float) -> void:
	_noise = clampf(value, 0.0, Tuning.METER_MAX)
	EventBus.noise_meter_changed.emit(_noise)


func _stop_giving(reason: EventBus.HeightStop) -> void:
	_giving = false
	EventBus.height_flow_stopped.emit(1, 2, reason)


func _flip(flag: StringName) -> bool:
	_flags[flag] = not _flags.get(flag, false)
	return _flags[flag]
