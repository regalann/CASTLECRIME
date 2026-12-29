class_name CrewBook
extends Node
## Ekibin ekranda görünen hâli: ad, renk sırası, boy, konuşma, saklanma, zindan.
## Listeyi UiSession verir, gerisini EventBus'tan dinler.

class Member:
	var peer_id := 0
	var name := ""
	var slot := 0             # kazağın rengi
	var hat := 0              # ThiefView.HATS'taki sırası; üsteki askıdan değişir
	var ready := false
	var height := Tuning.HEIGHT_BASE
	var talking := false
	var hidden := false
	var caught := false
	var grabbed := false

signal changed

## Bundan uzun oyuncu çömelse de 3 m'lik kapılardan geçemez (docs/tasarim.md, Boy aktarımı).
const DOOR_MAX_HEIGHT := 4.8

## Sıra numarasına göre.
var members: Array[Member] = []
var local_id := 1

var _known: Dictionary[int, Member] = {}


func _ready() -> void:
	EventBus.height_changed.connect(func(id: int, height: float) -> void:
		_member(id).height = height
		changed.emit())
	EventBus.talking_changed.connect(func(id: int, talking: bool) -> void:
		_member(id).talking = talking
		changed.emit())
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _set_hidden(id, true))
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _set_hidden(id, false))
	EventBus.player_caught.connect(func(id: int) -> void: _set_caught(id, true))
	EventBus.player_freed.connect(func(id: int) -> void: _set_caught(id, false))
	EventBus.player_grabbed.connect(func(id: int, _obstacle: int) -> void: _set_grabbed(id, true))
	EventBus.player_released.connect(func(id: int) -> void: _set_grabbed(id, false))
	EventBus.phase_changed.connect(_on_phase_changed)


## roster: peer_id -> { name, slot, hat, ready }
func set_roster(roster: Dictionary, my_id: int) -> void:
	local_id = my_id
	for id: int in _known.keys():
		if not roster.has(id):
			_known.erase(id)
	members.clear()
	for id: int in roster:
		var member := _member(id)
		member.name = roster[id].name
		member.slot = roster[id].slot
		member.hat = roster[id].hat
		member.ready = roster[id].ready
		members.append(member)
	members.sort_custom(func(a: Member, b: Member) -> bool: return a.slot < b.slot)
	changed.emit()


func local() -> Member:
	return _known.get(local_id)


func by_id(id: int) -> Member:
	return _known.get(id)


## Kendi boyu kapılardan geçmeye izin vermiyorsa true.
func stuck_in_room() -> bool:
	return local() != null and local().height > DOOR_MAX_HEIGHT


## Bu oyuncu `needed` boya çıksın diye en az kaç arkadaşın boyu gerekir. Ekibin bütün boyu yetmiyorsa 0.
func friends_needed(needed: float) -> int:
	var spare: Array[float] = []
	for member in members:
		if member.peer_id != local_id:
			spare.append(member.height - Tuning.HEIGHT_MIN)
	spare.sort()
	spare.reverse()
	var gap := needed - local().height
	for i in spare.size():
		gap -= spare[i]
		if gap <= 0.001:
			return i + 1
	return 0


static func color(slot: int) -> Color:
	return UiPalette.CREW[posmod(slot, UiPalette.CREW.size())]


func _member(id: int) -> Member:
	if not _known.has(id):
		var member := Member.new()
		member.peer_id = id
		_known[id] = member
	return _known[id]


func _set_hidden(id: int, value: bool) -> void:
	_member(id).hidden = value
	changed.emit()


func _set_caught(id: int, value: bool) -> void:
	_member(id).caught = value
	changed.emit()


func _set_grabbed(id: int, value: bool) -> void:
	_member(id).grabbed = value
	changed.emit()


func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase == EventBus.Phase.LOBBY:
		for id in _known:
			_known[id].hidden = false
			_known[id].caught = false
			_known[id].grabbed = false
		changed.emit()
