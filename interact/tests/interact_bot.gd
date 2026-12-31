class_name InteractBot
extends Node
## Ayrı süreçte çalışan istemci; test_interact_net.gd açar. Adres verilmezse hiçbir şey yapmaz.
##   godot --headless --path . res://interact/tests/interact_bot.tscn -- --address=127.0.0.1:24565 --name=Ada

var stage := HeistStage.new()

func _ready() -> void:
	var options := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not options.has("--address"):
		return
	stage.name = "Stage"
	stage.path = options.get("--castle", HeistStage.CASTLE)
	stage.save_path = options.get("--save", "")
	get_tree().root.add_child.call_deferred(stage)
	await stage.ready
	stage.go_online(false)
	NetTestLink.open(get_tree(), self)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	Net.identity = options.get("--name", "")
	Net.transport = EnetTransport.new()
	if Net.join(options["--address"], options.get("--name", "")) != OK:
		get_tree().quit(1)

func is_ready() -> bool:
	return stage.interaction.day != Interaction.NOTHING and stage.spawner.local_body() != null

func interact(key: StringName) -> void:
	stage.interaction.request_interact(Net.my_id(), key)

func release(key: StringName) -> void:
	stage.interaction.request_release(Net.my_id(), key)

func state_of(key: StringName) -> int:
	return stage.interaction.thing(key).state

## O şey için şu an önerilen iş.
func offer_of(key: StringName) -> StringName:
	var o := stage.offer_for(stage.spawner.local_body(), key)
	return o.action if o else &""

func use(look: Vector3) -> void:
	stage.interaction.request_use(Net.my_id(), look)

func select(slot: int) -> void:
	stage.interaction.request_select(Net.my_id(), slot)

## Bu makinede görünen durum: host'unkiyle karşılaştırılır.
func report() -> Dictionary:
	return snapshot(stage)

## Saklanırken kapağı aralar, nefesini tutar.
func hide_pose(pose: int) -> void:
	stage.interaction.request_hide_pose(Net.my_id(), pose)

static func snapshot(from: HeistStage) -> Dictionary:
	var hub := from.interaction
	var out := {"items": {}, "doors": {}, "hidden": {}, "jailed": {}, "active": {}, "inventory": from.seen(&"inventory_changed").back()}
	for i in hub.items.all():
		if i.state != GameItem.State.RESTING:
			out.items[i.item_id] = [i.state, i.holder, i.slot, i.value]
	for id: int in Net.players:
		out.hidden[id] = hub.hiding.is_hidden(id) and from.spawner.bodies[id].collision_layer == 0
		out.jailed[id] = hub.jail.has(id)
		out.active[id] = hub.items.active_slot(id)
	for m in from.level.markers(LevelMarker.Kind.DOOR):
		var door := hub.thing(StringName("door:%d" % m.id))
		if door and door.state != Door.CLOSED:
			out.doors[m.id] = door.state
	return out

## Üsten bu makinenin bildiği: kasa, seçili şato ve kamyonetin yanındakiler.
func hideout() -> Array:
	return hideout_of(stage)

## Dartın bu makinede görüneni: sıra, puan, en iyiler ve okların saplandığı yerler.
func darts() -> Array:
	return darts_in(stage)

static func darts_in(from: HeistStage) -> Array:
	var game := from.interaction.darts
	return [game.thrower, game.total, game.best,
			game._darts.map(func(dart: Node3D) -> Vector3: return dart.global_position.snappedf(0.01))]

## Masada kim nerede oturuyor: [sandalye, gövdesi orada ve çarpmıyor mu].
func seat_of(peer_id: int) -> Array:
	return seat_in(stage, peer_id)

static func seat_in(from: HeistStage, peer_id: int) -> Array:
	var chair := from.interaction.seats.chair_of(peer_id)
	var body := from.spawner.bodies[peer_id]
	if chair < 0:
		return [chair, body.collision_layer == 0]
	var place := from.interaction.thing(StringName("seat:%d" % chair)).global_position
	return [chair, body.collision_layer == 0 and body.global_position.distance_to(place) < 0.1]

static func hideout_of(from: HeistStage) -> Array:
	var stations := from.interaction.stations
	var shelf: Array = []
	for i: int in HideoutCatalog.TOOL_SLOTS.max():
		var piece := from.interaction.thing(StringName("packed:%d" % i)) as PackedPiece
		var item := from.interaction.items.item(ItemWorld.PACKED + i)
		if piece or item:
			shelf.append(piece.tag if piece else item.tag)
	return [from.interaction.day, stations.money, stations.castle, stations.upgrades, shelf]

## Bu makinede o oyuncunun eşyası elinde mi görünüyor?
func hand_gap(peer_id: int) -> float:
	return stage.hand_gap(peer_id)

func place_of(item_id: int) -> Vector3:
	return stage.interaction.items.item(item_id).global_position

func is_shown(item_id: int) -> bool:
	return stage.interaction.items.item(item_id).is_visible_in_tree()

func where() -> Vector3:
	return stage.spawner.local_body().global_position

func is_stunned(peer_id: int) -> bool:
	return stage.spawner.bodies[peer_id].is_stunned()

func wears_rag(peer_id: int) -> bool:
	return stage.interaction.wears_rag(peer_id)
