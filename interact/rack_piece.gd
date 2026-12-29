class_name RackPiece
extends StationPiece
## Alet rafındaki örnek: her dokunuşta geceye bir tane alınır, alınan kamyonetin yanında belirir. Örnek yerinde
## kalır; alındığı sıçramasından ve sesinden anlaşılır.

var tag: StringName
var _taken := 0

func _init(p_tag: StringName) -> void:
	super()
	tag = p_tag
	_show(ItemCatalog.make_model(tag, false))

func refresh(sudden: bool) -> void:
	var now := stations.tools.count(tag)
	if now > _taken and not sudden:
		_pop(&"item/pick_soft")
	_taken = now

func _offer() -> InteractOffer:
	var o := InteractOffer.new(InteractOffer.PACK, ItemCatalog.subject(tag))
	o.value = HideoutCatalog.TOOLS[tag]
	if stations.tools.size() >= stations.tool_slots():
		o.block(InteractOffer.TOOLS_FULL)
	elif o.value > stations.money:
		o.block(InteractOffer.TOO_EXPENSIVE)
	return o

func perform(_peer_id: int) -> void:
	EventBus.hideout_tool_requested.emit(tag, true)
