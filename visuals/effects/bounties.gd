class_name Bounties
extends Node
## Başlarına konan ödüller: her hırsızın bu oyunda kamyonete attığı ganimetin değeri. "Aranıyor" afişleri buradan okur.
## Adıyla tutulur ve bağlantı kopunca silinmez: geri gelenin numarası değişir, adı ve ödülü değişmez.

const GROUP := &"bounties"
const START := 50        # henüz bir şey çalmamış olanın ödülü

var _worth: Dictionary[String, int] = {}
var _carriers: Dictionary[int, int] = {}     # eşya -> onu son taşıyan

func _ready() -> void:
	add_to_group(GROUP)
	EventBus.item_picked_up.connect(func(item_id: int, peer_id: int) -> void: _carriers[item_id] = peer_id)
	EventBus.item_secured.connect(_on_item_secured)
	EventBus.phase_changed.connect(_on_phase_changed)

func of(thief: String) -> int:
	return START + _worth.get(thief, 0)

## Geri gelene o günün ganimeti baştan anlatılır; taşıyanı silinmiş eşya ikinci kez sayılmaz.
func _on_item_secured(item_id: int, value: int) -> void:
	var peer_id: int = _carriers.get(item_id, 0)
	_carriers.erase(item_id)
	if Net.players.has(peer_id):
		var thief := Net.players[peer_id].name
		_worth[thief] = _worth.get(thief, 0) + value

## Eşya numaraları her şatoda baştan verilir. İlk gün yeni oyundur.
func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	if phase == EventBus.Phase.LOBBY:
		_carriers.clear()
		if day == 1:
			_worth.clear()
