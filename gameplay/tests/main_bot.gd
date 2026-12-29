class_name MainBot
extends Node
## Asıl oyunu ayrı süreçte açan istemci. test_main.gd açar; port verilmezse hiçbir şey yapmaz.

const Main := preload("res://gameplay/main/main.tscn")

var main: GameMain
var emotes: Dictionary[int, StringName] = {}  # oyuncu -> duyulan son hareketi

## Düğüm yolu gerçek oyundaki gibi /root/Main olmalı, yoksa RPC'ler karşı tarafta yerini bulamaz.
static func open_main(tree: SceneTree) -> GameMain:
	var game: GameMain = Main.instantiate()
	tree.root.add_child(game)
	return game

## Ekibi yola çıkarır, soygun bu makinede açılana kadar bekler. Yalnızca host'ta çağrılır.
static func start_heist(game: GameMain, seconds := 30.0) -> bool:
	var director: GameDirector = game.world.get_node(^"Director")
	director.travel_time = 0.0
	var end := Time.get_ticks_msec() + seconds * 1000.0
	while Time.get_ticks_msec() < end:
		if not game.world.is_waiting():
			if director.state.phase == EventBus.Phase.HEIST:
				return true
			EventBus.phase_advance_requested.emit()
		await game.get_tree().process_frame
	return false

func _ready() -> void:
	var port := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--bot-port="):
			port = arg.get_slice("=", 1).to_int()
	if port == 0:
		return
	EventBus.session_ended.connect(func(_reason: StringName) -> void: get_tree().quit())
	EventBus.player_emoted.connect(func(id: int, emote: StringName) -> void: emotes[id] = emote)
	NetTestLink.open(get_tree(), self)
	await get_tree().process_frame
	main = open_main(get_tree())
	Net.transport = EnetTransport.new(port)
	Net.join("127.0.0.1", "Bora")

func report() -> Dictionary:
	var world := main.world
	return {
		"day": world.castles.day,
		"waiting": world.is_waiting(),
		"position": world.players.local_body().global_position,
		"heights": Net.players.keys().map(Net.height_of),
		"emotes": emotes,
		"outside": world.rig() != null and world.rig().outside.current,
	}

func give(target: int) -> void:
	EventBus.height_give_requested.emit(Net.my_id(), target)

func hold_key(action: StringName, down: bool) -> void:
	if down:
		Input.action_press(action)
	else:
		Input.action_release(action)

func emote(which: StringName) -> void:
	EventBus.emote_requested.emit(Net.my_id(), which)

## Bir şeyi kullanmak ister; o an önerilen eylemi ve engelini döndürür.
func use(key: StringName) -> Array:
	var interaction: Interaction = main.world.get_node(^"Interaction")
	var o := interaction.thing(key).offer(main.world.players.local_body())
	interaction.request_interact(Net.my_id(), key)
	return [o.action, o.blocker] if o else []

func leave() -> void:
	Net.leave()
