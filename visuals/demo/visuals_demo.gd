extends Node3D
## Işık ve efekt denemesi: godot --path . res://visuals/demo/visuals_demo.tscn
## 1-0 şatonun teması, Q kalite, O sahibin durumu, K kedinin durumu, C su/rüzgâr/çan, T boy aktarımı, G gürültü,
## P avludaki kamyonete ganimet, N kalan süre (gün ağarması), H saklanma görüntüsü.
## Fareyle bak, WASD ile uç. Buradaki yazılar geliştirici içindir, oyuna girmez.

const S := "res://assets/structure/"
const SPEED := 5.0
const LOOT: Array[StringName] = [&"crown", &"globe", &"mantel_clock", &"bust_marble", &"painting_portrait", &"painting_landscape", &"painting_cat", &"vase_porcelain", &"goblet_gold", &"sword_jeweled", &"coin_stack_medium", &"candelabra_silver", &"helmet_knight", &"statue_golden_cat", &"chest_gold", &"grandfather_clock", &"sword_shield_gold"]

class DemoLight extends Marker3D:
	var tag: StringName

class DemoHazard extends DemoLight:
	var id := 0
	var zone: AABB

class DemoCat extends Node3D:
	var cat_id := 0

@export_range(1, 10) var day := 1

var room := Node3D.new()
var visuals: Node3D = preload("res://visuals/visuals.tscn").instantiate()
var atmosphere: CastleAtmosphere = visuals.get_node(^"Atmosphere")
var players: Array[PlayerBody] = []
var _lamps: Array[Marker3D] = []
var _cat_state := EventBus.CatState.SLEEPING
var _owner_state := EventBus.OwnerState.SLEEPING
var _flowing := false
var _cycling := false
var _minutes := 10.0
var _hidden_in := -1

@onready var camera: Camera3D = $Camera

func _ready() -> void:
	add_child(room)
	_build()
	add_child(visuals)
	show_day(day)
	EventBus.cat_state_changed.emit(0, _cat_state)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func show_day(value: int) -> void:
	day = value
	atmosphere.dress_with(room, day, _lamps, [AABB(Vector3(-6, 0, 6), Vector3(12, 4, 12))])
	atmosphere.add_surroundings(AABB(Vector3(-7, 0, -7), Vector3(14, 4, 25)))
	atmosphere.add_hazards(_hazards_of(day))

## O şatonun alanlı engelleri salonda ya da avluda gösterilir.
func _hazards_of(value: int) -> Array[Marker3D]:
	var out: Array[Marker3D] = []
	for tag: StringName in Castles.obstacles(value):
		var hazard := DemoHazard.new()
		hazard.tag = tag
		hazard.zone = AABB(Vector3(-6, 0.05, 6.9), Vector3(12, 3, 11)) if tag == &"wind" else AABB(Vector3(-6, 0.05, -6), Vector3(12, 3, 12))
		room.add_child(hazard)
		hazard.position = Vector3(0, 2.6, -5.8)
		hazard.rotation.y = PI / 2
		out.append(hazard)
	return out

## Dönemli engeli açıp kapatır: su, rüzgâr, çan, horultu.
func toggle_cycle() -> void:
	_cycling = not _cycling
	for tag: StringName in Castles.obstacles(day):
		EventBus.castle_cycle_changed.emit(tag, _cycling)

func set_flow(on: bool) -> void:
	_flowing = on
	if on:
		EventBus.height_flow_started.emit(1, 2)
	else:
		EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)

## 10 dakikadan sona doğru, sonra baştan.
func pass_time() -> void:
	_minutes = 1.5 if _minutes > 2.0 else _minutes - 0.5 if _minutes > 0.0 else 10.0
	EventBus.heist_time_changed.emit(roundi(_minutes * 60.0))

## Kameranın elinden rastgele bir ganimet kamyonete uçar.
func load_van() -> void:
	var tag: StringName = LOOT.pick_random()
	for haul: VanHaul in atmosphere.find_children("*", "VanHaul", true, false):
		haul.put(ItemCatalog.make_model(tag, false), camera.global_position - camera.global_basis.z, VanHaul.POCKET, 10)

## Sırayla sandık, yatak, dolap, perde, sonra dışarısı.
func peek_next() -> void:
	EventBus.hide_exited.emit(_hidden_in, Net.my_id())
	_hidden_in = wrapi(_hidden_in + 1, -1, PeekView.PLACES.size())
	if _hidden_in >= 0:
		EventBus.hide_entered.emit(_hidden_in, Net.my_id())

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		camera.rotation.y -= event.relative.x * 0.003
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.003, -1.5, 1.5)
	if event is not InputEventKey or not event.is_pressed() or event.is_echo():
		return
	match (event as InputEventKey).keycode:
		KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		KEY_Q: atmosphere.quality = wrapi(atmosphere.quality + 1, 0, 3) as CastleAtmosphere.Quality
		KEY_C: toggle_cycle()
		KEY_T: set_flow(not _flowing)
		KEY_G: EventBus.noise_made.emit(Vector3(randf_range(-3, 3), 0.05, randf_range(-2, 3)), randf_range(0.2, 3.0), EventBus.NoiseKind.ITEM, 0)
		KEY_P: load_van()
		KEY_N: pass_time()
		KEY_H: peek_next()
		KEY_K:
			_cat_state = wrapi(_cat_state + 1, 0, 5) as EventBus.CatState
			EventBus.cat_state_changed.emit(0, _cat_state)
		KEY_O:
			_owner_state = wrapi(_owner_state + 1, 0, 4) as EventBus.OwnerState
			EventBus.owner_state_changed.emit(_owner_state)
		var key when key >= KEY_0 and key <= KEY_9:
			show_day(10 if key == KEY_0 else key - KEY_0)

func _process(delta: float) -> void:
	var move := Vector3(Input.get_axis(&"ui_left", &"ui_right"), 0, Input.get_axis(&"ui_up", &"ui_down"))
	move.x += float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A))
	move.z += float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	camera.translate(move.limit_length() * SPEED * delta)

## 12 x 12 m salon ve önünde avlu.
func _build() -> void:
	for x: float in [-4.0, 0.0, 4.0]:
		for z: float in [-4.0, 0.0, 4.0]:
			_put(S + "floor_wood_large_dark.glb", Vector3(x, 0, z))
			_put(S + "floor_wood_large_dark.glb", Vector3(x, 4.1, z), 0.0, PI)
		for z: float in [8.0, 12.0, 16.0]:
			_put(S + "floor_dirt_large.glb", Vector3(x, 0, z))
		_put(S + ("wall_pillar.glb" if x == 0.0 else "wall.glb"), Vector3(x, 0, -6.5))
		_put(S + ("wall_archedwindow_open.glb" if x != 0.0 else "wall_doorway.glb"), Vector3(x, 0, 6.5), PI)
	for z: float in [-4.0, 0.0, 4.0]:
		_put(S + ("wall_window_open.glb" if z == 0.0 else "wall.glb"), Vector3(6.5, 0, z), -PI / 2)
		_put(S + "wall.glb", Vector3(-6.5, 0, z), PI / 2)
	_put("res://assets/furniture/fireplace.glb", Vector3(-3.5, 0, -5.6))
	_put("res://assets/furniture/table_long.glb", Vector3(2.5, 0, 0.5))
	_put("res://assets/furniture/armchair.glb", Vector3(-4.0, 0, -2.4), PI * 0.8)
	_put("res://assets/furniture/bookcase_tall.glb", Vector3(3.6, 0, -5.7))
	_put("res://assets/loot/crown.glb", Vector3(2.5, 0.8, 0.2)).add_to_group(LootGlints.GROUP)
	_put("res://assets/loot/goblet_gold.glb", Vector3(2.6, 0.8, 1.2)).add_to_group(LootGlints.GROUP)
	_put("res://assets/loot/candelabra_silver.glb", Vector3(2.4, 0.8, -0.6)).add_to_group(LootGlints.GROUP)
	_put("res://assets/vehicles/getaway_van.glb", Vector3(3.0, 0, 14.5))
	_put("res://assets/hide_spots/hide_wardrobe.glb", Vector3(-5.6, 0, 1.0), PI / 2)
	_put("res://assets/props/chandelier.glb", Vector3(0, 4.05, 0))
	_put("res://assets/props/torch_mounted.glb", Vector3(5.85, 2.2, -3.5), -PI / 2)
	_put("res://assets/props/torch_mounted.glb", Vector3(-2.0, 2.2, 7.15))
	_lamp(&"chandelier", Vector3(0, 3.1, 0))
	_lamp(&"torch", Vector3(5.5, 2.7, -3.5), -PI / 2)
	_lamp(&"torch", Vector3(-2.0, 2.7, 7.5))
	_lamp(&"fireplace", Vector3(-3.5, 0.6, -5.1))
	for tag: StringName in PeekView.PLACES:
		var spot := LevelMarker.new()
		spot.tag = tag
		spot.id = PeekView.PLACES[tag]
		spot.add_to_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE])
		room.add_child(spot)
	var cat := DemoCat.new()
	cat.add_to_group(&"cats")
	cat.position = Vector3(-2.2, 0.06, -3.6)
	cat.add_child((load("res://assets/characters/cat_sleeping.glb") as PackedScene).instantiate())
	add_child(cat)
	for i in 2:
		var body: PlayerBody = preload("res://player/player.tscn").instantiate()
		body.peer_id = i + 1
		body.position = Vector3(-1.0 + i * 1.7, 0.1, 1.8)
		body.rotation.y = -PI / 2 if i == 0 else PI / 2
		add_child(body)
		players.append(body)
	EventBus.height_changed.emit(1, 1.35)
	EventBus.height_changed.emit(2, 2.35)

func _put(path: String, at: Vector3, yaw := 0.0, roll := 0.0) -> Node3D:
	var model := (load(path) as PackedScene).instantiate() as Node3D
	room.add_child(model)
	model.position = at
	model.rotation = Vector3(0.0, yaw, roll)
	return model

func _lamp(tag: StringName, at: Vector3, yaw := 0.0) -> void:
	var lamp := DemoLight.new()
	lamp.tag = tag
	room.add_child(lamp)
	lamp.position = at
	lamp.rotation.y = yaw
	_lamps.append(lamp)
