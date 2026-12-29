class_name ScoreBoard
extends Node3D
## Oyun köşesinin kara tahtası: solda dartın sırası ve en iyi elleri, sağda kâğıt masasında kazanılan eller.
## Başlangıcı yazının sol üst köşesidir (modelin `text` düğümü).

const COLUMN := 0.41     # m, iki sütunun arası
const ROWS := 4          # başlığın altına sığan satır
const NAME_LENGTH := 9   # sütuna sığan harf

var hub: Interaction
var _table: CardTable
var _dart := _column(0.0)
var _cards := _column(COLUMN)

func _ready() -> void:
	add_child(_dart)
	add_child(_cards)
	_table = hub.get_node_or_null(^"../CardTable") as CardTable
	hub.darts.changed.connect(write)
	if _table:
		_table.changed.connect(write)
	write()

func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		write()

func write() -> void:
	var rows := _ranking(hub.darts.best)
	if hub.darts.thrower:
		rows.push_front("> %s  %d" % [_name_of(hub.darts.thrower), hub.darts.landed()])
	_dart.text = "\n".join([tr(&"DARTS")] + rows.slice(0, ROWS))
	_cards.text = "\n".join([tr(&"BOARD_CARDS")] + _ranking(_table.view.get("wins", {}) if _table else {}).slice(0, ROWS))

static func _ranking(scores: Dictionary) -> Array:
	var ids := scores.keys()
	ids.sort_custom(func(a: int, b: int) -> bool: return scores[a] > scores[b])
	return ids.map(func(id: int) -> String: return "%s  %d" % [_name_of(id), scores[id]])

static func _name_of(peer_id: int) -> String:
	return Net.players[peer_id].name.left(NAME_LENGTH) if Net.players.has(peer_id) else str(peer_id)

static func _column(x: float) -> Label3D:
	var label := Label3D.new()
	label.position.x = x
	label.pixel_size = 0.0019
	label.font_size = 44
	label.outline_size = 0
	label.modulate = Color("f7f1dc")
	label.shaded = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label
