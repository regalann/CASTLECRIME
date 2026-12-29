class_name PackedPiece
extends StationPiece
## Üste, kamyonetin yanındaki rafta bu gece götürülecek alet. E ile geri konur, parası döner.

var index: int
var tag := &""

func _init(p_index: int) -> void:
	super()
	index = p_index

func refresh(sudden: bool) -> void:
	var now: StringName = stations.tools[index] if index < stations.tools.size() else &""
	if now == tag:
		return
	var added := tag == &""
	tag = now
	for child in _model.get_children():
		child.queue_free()
	if tag:
		_show(ItemCatalog.make_model(tag, false))
		if added and not sudden:
			_pop(&"item/pick_soft")

func _offer() -> InteractOffer:
	if tag == &"":
		return null
	var o := InteractOffer.new(InteractOffer.PUT_BACK, ItemCatalog.subject(tag))
	o.value = HideoutCatalog.TOOLS[tag]
	return o

func perform(_peer_id: int) -> void:
	EventBus.hideout_tool_requested.emit(tag, false)
