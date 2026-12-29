class_name HideoutBook
extends Node
## Üssün ekranda görünen hâli: kasa, geliştirmeler, gecenin aletleri ve şatosu. Hepsini host hideout_changed ile söyler.

signal changed

var money := 0
## Son gecenin kasaya etkisi: artı ise hedefi aşan ganimet, eksi ise kefalet. Lobide sıfırlanır.
var gained := 0
var upgrades := {}
var tools := []
var castle := 1
## Açık olan son şato.
var open := 1
## Sonuç ekranından sonra haritada seçili gelecek şato.
var next := 1
## Ekip üste mi? Durakların açıklaması yalnızca burada yazılır.
var here := true
## Host'tan ilk haber geldi mi? Gelene kadar kasa boş sanılmasın.
var known := false
## Gecenin sonucu geldi, kasanın yeni hâli bekleniyor.
var _settling := false


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.hideout_changed.connect(_on_hideout_changed)


## Odadan çıkınca: başka odanın kasasıyla karşılaştırılmasın.
func reset() -> void:
	known = false
	_settling = false
	money = 0
	gained = 0
	upgrades = {}
	tools = []
	changed.emit()


func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	here = phase == EventBus.Phase.LOBBY
	_settling = phase in [EventBus.Phase.RESULTS, EventBus.Phase.GAME_OVER, EventBus.Phase.VICTORY]
	gained = 0
	changed.emit()


func _on_hideout_changed(state: Dictionary) -> void:
	if _settling and known:
		gained = int(state.money) - money
	_settling = false
	known = true
	money = state.money
	upgrades = state.upgrades
	tools = state.tools
	castle = state.castle
	open = state.open
	next = state.get("next", open)
	changed.emit()


func level(id: StringName) -> int:
	return upgrades.get(id, 0)


func tool_slots() -> int:
	return HideoutCatalog.TOOL_SLOTS[level(&"tool_rack")]


## Nişandaki durağın altına yazılan açıklama; söylenecek bir şey yoksa boş.
func note(subject: StringName, players: int) -> String:
	var name_of := String(subject)
	if not here:
		return ""
	if name_of.begins_with("UPGRADE_"):
		return _upgrade_note(StringName(name_of.trim_prefix("UPGRADE_").to_lower()))
	if name_of.begins_with("CASTLE_"):
		return _castle_note(StringName(name_of.trim_prefix("CASTLE_").to_lower()), players)
	if name_of.begins_with("ITEM_"):
		return tr(&"HIDEOUT_TOOLS") % [tools.size(), tool_slots()]
	return ""


## Alınacak basamağı ve etkisini söyler; hepsi alındıysa sonuncuyu.
func _upgrade_note(id: StringName) -> String:
	var steps := HideoutCatalog.max_level(id)
	if steps == 0:
		return ""
	var step := mini(level(id) + 1, steps)
	var effect := ""
	match id:
		&"felt_soles":
			effect = tr(&"HIDEOUT_FELT_SOLES") % _less(HideoutCatalog.SOLES_STEP_NOISE[step])
		&"tool_rack":
			effect = tr(&"HIDEOUT_TOOL_RACK") % HideoutCatalog.TOOL_SLOTS[step]
		&"carry_strap":
			effect = tr(&"HIDEOUT_CARRY_STRAP") % _less(HideoutCatalog.STRAP_SLOWDOWN[step])
		&"snow_chain":
			effect = tr(&"HIDEOUT_SNOW_CHAIN")
	var count := tr(&"HIDEOUT_LEVEL") % [step, steps]
	return count if effect == "" else "%s: %s" % [count, effect]


static func _less(share: float) -> int:
	return roundi((1.0 - share) * 100.0)


## Haritadaki şatonun hedefi; daha önce soyulduysa sahibinin tetikte olduğu.
func _castle_note(id: StringName, players: int) -> String:
	for day in range(1, open + 1):
		if Castles.for_day(day).id == id:
			var goal := "%s %s" % [tr(&"HUD_TARGET"), UiText.money(DayRules.quota(day, players))]
			return goal if day >= open else "%s, %s" % [goal, tr(&"HIDEOUT_ROBBED")]
	return ""
