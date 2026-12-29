class_name NetGameBot
extends Node
## Asıl oyunu ayrı süreçte açan istemci. test_net_shelves.gd açar; kapı verilmezse hiçbir şey yapmaz.
##   godot --headless --path . res://net/tests/net_game_bot.tscn -- --port=24565 --name=Ada

var main: GameMain
var refits := 0

## Bu makinenin gördüğü şato: kişi sayısı, eşya noktalarının ve yerinden oynamamış eşyaların tutma yüksekliği,
## noktadaki eşya ve değeri, noktasında durmayan (raf taşınınca geride kalan) eşyalar. Eşyanın görüntüsü host'tan akar, tutma noktasını
## her makine kendisi hesaplar; ikisi ayrı ayrı yanlış olabilir.
static func snapshot(world: GameWorld) -> Dictionary:
	var castle: Level = world.castles.castle if world else null
	var result := {"ready": world != null and not world.is_waiting(), "crew": castle.players if castle else 0,
			"shelves": {}, "items": {}, "loot": {}, "left_behind": []}
	if castle:
		var items := (world.get_node(^"Interaction") as Interaction).items
		for item in items.all():
			if item.state == GameItem.State.RESTING:
				result.items[item.item_id] = item.grab_point().y
		for marker in castle.markers(LevelMarker.Kind.LOOT):
			result.shelves[marker.id] = marker.global_position.y
			result.loot[marker.id] = "%s %d%s" % [marker.tag, marker.value, " gözde" if marker.star else ""]
			var item := items.item(ItemWorld.SOURCES[&"level_loot"] + marker.id)
			if item == null or item.state != GameItem.State.RESTING:
				continue
			var body := item.global_position + Vector3.UP * InteractTuning.GRAB_HEIGHT
			if maxf(item.grab_point().distance_to(marker.global_position), body.distance_to(marker.global_position)) > 0.01:
				result.left_behind.append(item.item_id)
	return result

func _ready() -> void:
	var options := {}
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--") and "=" in arg:
			options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	if not options.has("--port"):
		return
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	EventBus.castle_heights_changed.connect(func() -> void: refits += 1)
	NetTestLink.open(get_tree(), self)
	await get_tree().process_frame
	# Düğüm yolu gerçek oyundaki gibi /root/Main olmalı, yoksa RPC'ler karşı tarafta yerini bulamaz.
	main = MainBot.open_main(get_tree())
	Net.transport = EnetTransport.new(options["--port"].to_int())
	Net.identity = options.get("--name", "")
	if Net.join("127.0.0.1", options.get("--name", "")) != OK:
		get_tree().quit(1)

# --- Testin istedikleri ---

## refits: kurulu şatonun rafları kaç kez yeniden yerleşti.
func report() -> Dictionary:
	var result := snapshot(main.world)
	result.refits = refits
	return result

func leave() -> void:
	Net.leave.call_deferred()
