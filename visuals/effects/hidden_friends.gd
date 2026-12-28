class_name HiddenFriends
extends Node
## Kimin nereye saklandığını izler, sandığa ve perdeye girenin dışarı bakan başını koyar (PeekingHead). Saklananın
## gövdesi çizilmez (interact/hiding.gd), arkadaşları onu başından tanır. Kendi ekranında kendi başı yoktur.

## Yeri veya gövdesi henüz kurulmamış olanlar: soygunun ortasında katılan, haberi şatosundan önce alır.
var _waiting: Dictionary[int, int] = {}          # oyuncu -> yer
var _heads: Dictionary[int, PeekingHead] = {}    # oyuncu -> başı
var _states: Dictionary[int, int] = {}           # yer -> HideSpot'un durumu

func _ready() -> void:
	EventBus.hide_entered.connect(func(spot_id: int, peer_id: int) -> void:
		_forget(peer_id)
		if peer_id != Net.my_id():
			_waiting[peer_id] = spot_id)
	EventBus.hide_exited.connect(func(_spot_id: int, peer_id: int) -> void: _forget(peer_id))
	EventBus.hide_state_changed.connect(func(spot_id: int, state: int) -> void: _states[spot_id] = state)
	EventBus.talking_changed.connect(func(peer_id: int, talking: bool) -> void:
		if is_instance_valid(_heads.get(peer_id)):
			_heads[peer_id].talking = talking)
	EventBus.player_left.connect(_forget)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _forget_all())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _forget_all())

func _process(_delta: float) -> void:
	for peer_id: int in _waiting.keys():
		_place(peer_id, _waiting[peer_id])
	for peer_id: int in _heads.keys():
		if is_instance_valid(_heads[peer_id]):
			_heads[peer_id].state = _states.get(_heads[peer_id].spot_id, 0)

func _place(peer_id: int, spot_id: int) -> void:
	var spot := LidEffects.find(get_tree(), spot_id)
	var who := (get_parent() as WorldEffects).body(peer_id)
	if spot == null or who == null:
		return
	_waiting.erase(peer_id)
	var views := who.find_children("*", "ThiefView", false, false)
	if views and spot.get(&"tag") in PeekingHead.PLACES:
		_heads[peer_id] = PeekingHead.put(spot, who, views[0])
		# Konuşurken saklanan susmuş sayılmasın; gövdesindeki çizgiler sürdüğünü bilir.
		for lines: VoiceLines in views[0].find_children("*", "VoiceLines", true, false):
			_heads[peer_id].talking = lines.talking

func _forget(peer_id: int) -> void:
	_waiting.erase(peer_id)
	if is_instance_valid(_heads.get(peer_id)):
		_heads[peer_id].queue_free()
	_heads.erase(peer_id)

func _forget_all() -> void:
	for peer_id: int in _waiting.keys() + _heads.keys():
		_forget(peer_id)
	_states.clear()
