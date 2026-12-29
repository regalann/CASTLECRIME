class_name Stations
extends Node3D
## Üs: harita masası, tezgâh ve alet rafının üstündekiler, kamyonetin yanındaki alet rafı. Kasayı ve kuralları
## rules/ tutar, sonucu hideout_changed ile her makineye anlatır; burası onu gösterir ve isteği host'ta yayar.
## Götürülen aletler şatoda aynı rafta gerçek eşya olur (ItemWorld.add_packed). Tasarımı: docs/us.md.

const SHELF := "res://assets/hideout/van_shelf.glb"
const MAP_COLUMNS := 5

var hub: Interaction
## Son hideout_changed ve taşıdıkları.
var state: Dictionary = {}
var money := 0
var tools: Array = []
var upgrades: Dictionary = {}
var castle := 0   # bu gece gidilecek
var open := 0     # açık olan son şato
var needs: Array = []      # onun kapısının istediği ama üste olmayanlar
var treasures: Array = []  # şatolardan getirilen özel eşyalar

var _pieces: Array[StationPiece] = []
var _packed: Array[StringName] = []   # bu şatoya getirilenler
var _van := Node3D.new()              # kamyonetin rafı ve aletlerin noktaları

func _ready() -> void:
	add_child(_van)
	EventBus.hideout_changed.connect(_on_hideout_changed)

func level(upgrade: StringName) -> int:
	return upgrades.get(upgrade, 0)

func tool_slots() -> int:
	return HideoutCatalog.TOOL_SLOTS[level(&"tool_rack")]

func clear() -> void:
	_pieces.clear()  # düğümleri hub siler
	_packed.clear()
	for child in _van.get_children():
		child.queue_free()

func build() -> void:
	if not hub.in_hideout():
		if hub.is_host() and tools:
			_sync_packed.rpc(hub.day, tools)
		return
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_station"):
		match marker.tag:
			&"map":
				_lay(marker, Castles.LIST.size(), MAP_COLUMNS, func(i: int) -> StationPiece: return MapPiece.new(i + 1))
			&"bench":
				var ids := HideoutCatalog.UPGRADES.keys()
				_lay(marker, ids.size(), ids.size(), func(i: int) -> StationPiece: return BenchPiece.new(ids[i]))
			&"rack":
				var tags := HideoutCatalog.TOOLS.keys()
				_lay(marker, tags.size(), tags.size(), func(i: int) -> StationPiece: return RackPiece.new(tags[i]))
			&"hats":
				_lay(marker, ThiefView.HATS.size(), 3, func(i: int) -> StationPiece: return HatPiece.new(i))
			&"cards":
				hub.seats.build(marker)
			&"dart":
				hub.darts.build(marker)
			&"scores":
				var board := ScoreBoard.new()
				board.hub = hub
				marker.model.find_child("text", true, false).add_child(board)
	var places := _hang_shelf()
	for i in places.size():
		_put(StringName("packed:%d" % i), PackedPiece.new(i), places[i])
	for piece in _pieces:
		piece.refresh(true)

## Durağın üstüne `count` şey dizer: modelinde slot_1, slot_2... düğümleri varsa onlara, yoksa boş alanına.
func _lay(marker: LevelMarker, count: int, columns: int, make: Callable) -> void:
	for i in count:
		var slot := marker.model.find_child("slot_%d" % (i + 1), true, false) as Node3D if marker.model else null
		var at := slot.global_transform.orthonormalized() if slot \
				else marker.global_transform * Transform3D(Basis.IDENTITY, grid(i, count, columns, marker.settings.size))
		_put(StringName("%s:%d" % [marker.tag, i + 1]), make.call(i), at)

## Boş alandaki i. yer. Yılan gibi dizilir: yakın sıra soldan sağa, arkadaki sağdan sola; şatoların yolu böyle uzar.
static func grid(i: int, count: int, columns: int, size: Vector2) -> Vector3:
	var row := i / columns
	var column := i % columns if row % 2 == 0 else columns - 1 - i % columns
	var rows := ceili(count / float(columns))
	return Vector3(((column + 0.5) / columns - 0.5) * size.x, 0.0, (0.5 - (row + 0.5) / rows) * size.y)

func _put(key: StringName, piece: StationPiece, at: Transform3D) -> void:
	piece.stations = self
	hub.add_thing(key, piece)
	piece.global_transform = at
	_pieces.append(piece)

## Rafı kamyonetin şoför yanına asar, aletlerin yerlerini döndürür. Kamyonet yoksa boş.
func _hang_shelf() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var door := get_tree().get_first_node_in_group(&"level_driver_door") as Node3D
	if door == null:
		return out
	_van.global_transform = door.global_transform * Transform3D(Basis.IDENTITY, InteractTuning.SHELF_CENTER)
	var shelf := _shelf_model()
	_van.add_child(shelf)
	var most: int = HideoutCatalog.TOOL_SLOTS.max()
	for i in most:
		# Kapıya yakın olan önce dolar.
		out.append(_van.global_transform * Transform3D(Basis.IDENTITY,
				Vector3((i - (most - 1) * 0.5) * InteractTuning.SHELF_STEP, 0.0, 0.16)))
	return out

## Modeli gelene kadar düz bir tahta.
static func _shelf_model() -> Node3D:
	if ResourceLoader.exists(SHELF):
		return (load(SHELF) as PackedScene).instantiate()
	var board := MeshInstance3D.new()
	var pen := LowPoly.new()
	pen.strip(Vector2(-0.85, 0.15), Vector2(0.85, 0.15), 0.28, -0.04, 0.0, Color("8a5a34"))
	board.mesh = pen.commit()
	board.material_override = LowPoly.paint()
	return board

# --- Soygunda ---

## Getirilenler: listeyi host şatosu kurulurken bir kez belirler, kullandıkça kısalan `tools` değildir;
## sonradan katılanda da aynı alet aynı numarayı alır.
@rpc("authority", "call_local", "reliable")
func _sync_packed(for_day: int, tags: Array) -> void:
	if for_day != hub.day or _packed:
		return
	_packed.assign(tags)
	hub.items.add_packed(_packed, _hang_shelf(), _van)

func send_packed_to(peer_id: int) -> void:
	if _packed:
		_sync_packed.rpc_id(peer_id, hub.day, _packed)

# --- Kasa ---

func _on_hideout_changed(now: Dictionary) -> void:
	state = now
	money = state.money
	upgrades = state.upgrades
	tools = state.tools
	castle = state.castle
	open = state.open
	needs = state.needs
	treasures = state.treasures
	for piece in _pieces:
		piece.refresh(false)
