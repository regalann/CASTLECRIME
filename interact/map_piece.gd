class_name MapPiece
extends StationPiece
## Harita masasındaki şato maketi: dokununca gecenin şatosu olur.

const MODELS := "res://visuals/hideout/castle_model.gd"
const FLAG_AT := Vector3(0.13, 0.0, -0.13)   # maketin sağ arka köşesi; önünde bekçisi ve altınları durur

var day: int
var _castle: Node3D
var _flag := ItemCatalog.make_model(&"map_flag", false)

func _init(p_day: int) -> void:
	super()
	day = p_day
	_castle = load(MODELS).of(day) if ResourceLoader.exists(MODELS) else ItemCatalog.make_model(&"map_castle", false)
	_show(_castle)
	_flag.position = FLAG_AT
	_flag.hide()
	add_child(_flag)

## Örtüsünü ve pencerelerini maket kendisi değiştirir; ona yalnızca doğmadan önceki hâli anlatılır.
func refresh(sudden: bool) -> void:
	if sudden and stations.state and _castle.has_method(&"show_state"):
		_castle.call(&"show_state", stations.state, true)
	var chosen := stations.castle == day
	if chosen and not _flag.visible and not sudden:
		_pop(&"item/pick_wood")
	_flag.visible = chosen

func _offer() -> InteractOffer:
	var o := InteractOffer.new(InteractOffer.CHOOSE_CASTLE, StringName("CASTLE_" + String(Castles.for_day(day).id).to_upper()))
	if day > stations.open:
		o.block(InteractOffer.CASTLE_LOCKED)
	elif day == stations.open and stations.needs:
		o.block(StringName("BLOCK_NEEDS_" + String(stations.needs[0]).to_upper()))
	elif day == stations.castle:
		o.block(InteractOffer.CASTLE_CHOSEN)
	return o

func perform(_peer_id: int) -> void:
	EventBus.hideout_castle_requested.emit(day)
