class_name Obstacles
extends Node3D
## Şatonun kollarını, kilitli kapılarını, vitrinlerini, kasasını ve alanlarını (zemin, su, rüzgâr, sis) seviye
## noktalarından kurar.
## Canlılar ai/ masasınındır; onlara kolun durumu switch_changed ile gider.

const PLANKS := "res://assets/obstacles/floor_creaky.glb"
const PLANK_TILE := 2.0

var hub: Interaction
var _cycles: Dictionary[StringName, bool] = {}   # şato saatinde şu an açık olanlar
var _tides: Array[WaterZone] = []
var _winds: Array[WindZone] = []
var _fogs: Array[FogCough] = []

func _ready() -> void:
	EventBus.castle_cycle_changed.connect(_on_cycle_changed)
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.LOBBY:
			_cycles.clear())

func clear() -> void:
	_tides.clear()
	_winds.clear()
	_fogs.clear()
	for child in get_children():
		child.queue_free()

func build() -> void:
	clear()
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_switch"):
		var part := _make_switch(marker)
		if part:
			hub.add_thing(StringName("switch:%d" % marker.id), part)
			_place(part, marker)
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_hazard"):
		match marker.tag:
			&"creaky_floor", &"gold_floor":
				_add_floor(marker)
			&"tide":
				_add_tide(marker)
			&"wind":
				_add_wind(marker)
			&"fog":
				_add_fog(marker)
			&"glass":
				var glass := GlassCase.new()
				glass.setup(marker, hub.day)
				hub.add_thing(StringName("glass:%d" % marker.id), glass)
				glass.global_transform = marker.global_transform
			&"portrait":
				var cover := Cover.new()
				cover.setup(marker)
				hub.add_thing(StringName("cover:%d" % marker.id), cover)
				# Örtünün asıldığı yer tablonun üst kenarıdır.
				cover.global_transform = marker.global_transform
				cover.global_position.y += marker.floor_y + CastleTuning.HIGH_REACH - marker.position.y
				cover.dress(marker)
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_safe"):
		var safe := WallSafe.new()
		safe.setup(marker)
		hub.add_thing(StringName("safe:%d" % marker.id), safe)
	hub.add_thing(&"rescue", Rescue.new())
	hub.add_thing(&"soldier_key", KeyPuller.new())
	for tag: StringName in _cycles:
		_apply_cycle(tag, _cycles[tag])

func _place(part: HighSwitch, marker: LevelMarker) -> void:
	part.global_transform = marker.global_transform
	if part is ChandelierSwitch:
		(part as ChandelierSwitch).place_lamp()
	elif part is Cover:
		(part as Cover).dress(_hazard(marker.settings.hazard))

func _make_switch(marker: LevelMarker) -> HighSwitch:
	var hazard := _hazard(marker.settings.get("hazard", -1))
	if hazard == null:
		return null
	match marker.tag:
		&"geese":
			var latch := CoopLatch.new()
			latch.setup(marker)
			latch.gate = _coop_gate(hazard)
			return latch
		&"cuckoo":
			var cuckoo := Cuckoo.new()
			cuckoo.setup(marker)
			cuckoo.setup_clock(hazard, castle_of(marker))
			return cuckoo
		&"ghost":
			var lamp := ChandelierSwitch.new()
			lamp.setup(marker)
			lamp.lamp_marker = _marker_in(&"level_light", marker.settings.get("light", -1))
			return lamp
		&"fog":
			return _set_up(VentLever.new(), marker)
		&"soldiers":
			return _set_up(MusicCrank.new(), marker)
		&"parrot":
			return _set_up(Cover.new(), marker)
	return null

func _set_up(part: HighSwitch, marker: LevelMarker) -> HighSwitch:
	part.setup(marker)
	return part

func _hazard(id: int) -> LevelMarker:
	return _marker_in(&"level_hazard", id)

func _marker_in(group: StringName, id: int) -> LevelMarker:
	for marker: LevelMarker in get_tree().get_nodes_in_group(group):
		if marker.id == id:
			return marker
	return null

## Kilitli kapının engeli, kapının tam önündeki HAZARD noktasıdır.
func make_door(marker: LevelMarker) -> Door:
	var lock: StringName = marker.settings.get("lock", &"")
	var door: LockedDoor = null
	match lock:
		&"voice_door":
			door = VoiceDoor.new()
		&"height_gate":
			door = HeightGate.new()
		_:
			return Door.new()
	for hazard: LevelMarker in get_tree().get_nodes_in_group(&"level_hazard"):
		if hazard.tag == lock and InteractRules.flat_distance(hazard.global_position, marker.global_position) < 1.0 \
				and absf(hazard.global_position.y - marker.global_position.y) < 1.0:
			door.setup_lock(hazard)
	return door

func is_cycle_on(tag: StringName) -> bool:
	return _cycles.get(tag, false)

func _on_cycle_changed(tag: StringName, on: bool) -> void:
	_cycles[tag] = on
	_apply_cycle(tag, on)

func _apply_cycle(tag: StringName, on: bool) -> void:
	if tag == &"tide":
		for water in _tides:
			water.target_depth = CastleTuning.TIDE_DEPTH if on else 0.0
	elif tag == &"wind":
		for gust in _winds:
			gust.active = on

static func castle_of(marker: LevelMarker) -> Level:
	var at: Node = marker
	while at and not at is Level:
		at = at.get_parent()
	return at

## Avlu ile kümes arasındaki kapı. Açık başlar.
func _coop_gate(geese: LevelMarker) -> Door:
	var coop := castle_of(geese).layout.room_at((geese.settings.coop as AABB).get_center())
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_door"):
		if marker.room.split("|").has(String(coop)) and marker.room.split("|").has(String(geese.room)):
			var gate := hub.thing(StringName("door:%d" % marker.id)) as Door
			if gate:
				gate.by_hand = false
				gate.opens_for_creatures = false
				gate.start_open()
			return gate
	return null

## Alanı noktanın kutusuna oturtur. `yaw`: alanın önü (-Z) nereye baksın.
func _lay_zone(zone: BodyZone, marker: LevelMarker, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	zone.size = (turn.inverse() * marker.zone.size).abs()
	add_child(zone)
	var middle := marker.zone.get_center()
	zone.global_transform = castle_of(marker).global_transform * Transform3D(turn, Vector3(middle.x, marker.zone.position.y, middle.z))

func _add_tide(marker: LevelMarker) -> void:
	var water := WaterZone.new()
	_lay_zone(water, marker)
	_tides.append(water)

## Rüzgâr noktanın +Z yönüne eser, WindZone ise kendi -Z'sine.
func _add_wind(marker: LevelMarker) -> void:
	var gust := WindZone.new()
	_lay_zone(gust, marker, marker.rotation.y + PI)
	_winds.append(gust)

func _add_fog(marker: LevelMarker) -> void:
	var fog := FogCough.new()
	fog.hub = hub
	fog.marker = marker
	fog.castle = castle_of(marker)
	add_child(fog)
	_fogs.append(fog)

func wears_rag(peer_id: int) -> bool:
	return _fogs.any(func(fog: FogCough) -> bool: return fog.wears_rag(peer_id))

func _add_floor(marker: LevelMarker) -> void:
	var ground := FloorZone.new()
	ground.tag = marker.tag
	_lay_zone(ground, marker)
	if marker.tag == &"creaky_floor":
		_lay_planks(ground, marker.floor_y - marker.zone.position.y)

## Oynak tahtalar döşemenin üstünde görünür ki basmadan belli olsun.
func _lay_planks(ground: FloorZone, floor_y: float) -> void:
	var tile := (load(PLANKS) as PackedScene).instantiate()
	var count := Vector2i(maxi(roundi(ground.size.x / PLANK_TILE), 1), maxi(roundi(ground.size.z / PLANK_TILE), 1))
	var step := Vector3(ground.size.x / count.x, 0.0, ground.size.z / count.y)
	var stretch := Basis.from_scale(Vector3(step.x / PLANK_TILE, 1.0, step.z / PLANK_TILE))
	for plank: MeshInstance3D in tile.find_children("plank_*", "MeshInstance3D", true, false):
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = plank.mesh
		many.instance_count = count.x * count.y
		for i in many.instance_count:
			var at := Vector3((i % count.x + 0.5) * step.x - ground.size.x * 0.5, floor_y,
					(i / count.x + 0.5) * step.z - ground.size.z * 0.5)
			many.set_instance_transform(i, Transform3D(stretch, at) * plank.transform)
		var view := MultiMeshInstance3D.new()
		view.multimesh = many
		ground.add_child(view)
	tile.free()
