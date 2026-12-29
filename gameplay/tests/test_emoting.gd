extends TestCase
## Host'un emote kuralı: kimin isteği kabul edilir, yapılan ne zaman biter.

const Player := preload("res://player/player.tscn")
const FINGER := &"middle_finger"
const TWERK := &"twerk"

var rules: Emoting
var body: PlayerBody
var news: Array = []

func before_each() -> void:
	news.clear()
	EventBus.player_emoted.connect(_on_emoted)
	rules = Emoting.new()
	add_child(rules)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	ground.add_child(shape)
	add_child(ground)
	body = Player.instantiate()
	body.peer_id = 7
	add_child(body)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	await frames(5)

func after_each() -> void:
	EventBus.player_emoted.disconnect(_on_emoted)

func _on_emoted(id: int, emote: StringName) -> void:
	news.append([id, emote])

func _ask(emote: StringName) -> void:
	EventBus.emote_requested.emit(7, emote)

func _load(big: StringName) -> void:
	EventBus.inventory_changed.emit(7, [&"ITEM_CROWN", &"", &"", &"", &"", big] as Array[StringName], 0)

func test_accepts_and_ends_on_time() -> void:
	_ask(FINGER)
	equal("herkese duyurulur", news, [[7, FINGER]])
	await frames(int(Emotes.SECONDS[FINGER] * 60.0) - 10)
	equal("süresi dolmadan bitmez", news.size(), 1)
	await frames(20)
	equal("süresi dolunca biter", news, [[7, FINGER], [7, &""]])

func test_unknown_names_and_strangers_are_ignored() -> void:
	_ask(&"dab")
	EventBus.emote_requested.emit(99, FINGER)
	equal("kimse bir şey yapmaz", news, [])

func test_every_emote_is_accepted_and_lasting_ones_do_not_start_over() -> void:
	for emote in Emotes.ALL:
		_ask(emote)
		equal("yenisi öncekinin yerini alır", news.back(), [7, emote])
	news.clear()
	_ask(TWERK)
	_ask(TWERK)
	equal("süren twerk baştan başlamaz", news, [[7, TWERK]])
	_ask(&"")
	_ask(&"")
	equal("bırakınca bir kez biter", news, [[7, TWERK], [7, &""]])

func test_tapping_again_repeats_but_not_every_frame() -> void:
	_ask(FINGER)
	_ask(FINGER)
	equal("peş peşe iki istek", news.size(), 1)
	await frames(int(Emoting.REPEAT_GAP * 60.0) + 3)
	_ask(FINGER)
	equal("az sonra yeniden kaldırır", news.size(), 2)

## Her engel iki yönlü denenir: varken yapılamaz, yaparken başlarsa hareket biter, kalkınca yine yapılır.
func test_blockers() -> void:
	var blocks: Array[Array] = [
		["büyük eşya", func() -> void: _load(&"ITEM_CLOCK"), func() -> void: _load(&"")],
		["saklanma", EventBus.hide_entered.emit.bind(3, 7), EventBus.hide_exited.emit.bind(3, 7)],
		["engel tuttu", EventBus.player_grabbed.emit.bind(7, 12), EventBus.player_released.emit.bind(7)],
		["yakalandı", EventBus.player_caught.emit.bind(7), EventBus.player_freed.emit.bind(7)],
		["boy veriyor", EventBus.height_flow_started.emit.bind(7, 8),
			EventBus.height_flow_stopped.emit.bind(7, 8, EventBus.HeightStop.RELEASED)],
		["boy alıyor", EventBus.height_flow_started.emit.bind(8, 7),
			EventBus.height_flow_stopped.emit.bind(8, 7, EventBus.HeightStop.RELEASED)],
		["kapak tutuyor", EventBus.hide_held.emit.bind(3, 7, Vector3.ZERO), EventBus.hide_held.emit.bind(3, 0, Vector3.ZERO)],
	]
	for block in blocks:
		news.clear()
		_ask(TWERK)
		(block[1] as Callable).call()
		await frames(2)
		equal("%s: hareketi bitirir" % block[0], news, [[7, TWERK], [7, &""]])
		_ask(FINGER)
		equal("%s: varken yapılamaz" % block[0], news.size(), 2)
		(block[2] as Callable).call()
		_ask(FINGER)
		equal("%s: geçince yapılır" % block[0], news.back(), [7, FINGER])
		_ask(&"")

func test_someone_elses_trouble_is_not_mine() -> void:
	EventBus.hide_entered.emit(3, 8)
	EventBus.player_grabbed.emit(8, 12)
	EventBus.hide_held.emit(3, 9, Vector3.ZERO)
	EventBus.height_flow_started.emit(8, 9)
	EventBus.inventory_changed.emit(8, [&"", &"", &"", &"", &"", &"ITEM_CLOCK"] as Array[StringName], 5)
	_ask(FINGER)
	equal("arkadaşın işi engel değil", news, [[7, FINGER]])

func test_small_loot_is_fine() -> void:
	_load(&"")
	equal("küçük eşya engel değil", rules.blocker(body), &"")
	_load(&"ITEM_CLOCK")
	equal("büyük eşyanın uyarısı var", rules.blocker(body), Emoting.HANDS_FULL)

func test_stunned() -> void:
	_ask(TWERK)
	EventBus.player_stunned.emit(7, 8, 0.3)
	await frames(2)
	equal("sersemleyince biter", news, [[7, TWERK], [7, &""]])
	_ask(FINGER)
	equal("sersemken yapılamaz", news.size(), 2)
	await frames(25)
	_ask(FINGER)
	equal("ayılınca yapılır", news.back(), [7, FINGER])

func test_swimming() -> void:
	body.gait = MovementRules.Gait.SWIM
	equal("yüzerken yapılamaz", rules.blocker(body), Emoting.BUSY)

## Hücrede beklerken yapılabilir; yalnızca yakalanma anındaki çırpınma engeldir.
func test_prisoner_can_taunt() -> void:
	EventBus.player_caught.emit(7)
	_ask(FINGER)
	equal("çırpınırken yapılamaz", news, [])
	await frames(int(Emoting.CAUGHT_TIME * 60.0) + 3)
	_ask(FINGER)
	equal("hücrede yapılır", news, [[7, FINGER]])

func test_walking_ends_only_whole_body_ones() -> void:
	_ask(FINGER)
	body.move_input = Vector2(0.0, -1.0)
	await frames(60)
	equal("yürürken parmağı havada kalır", news, [[7, FINGER]])
	body.move_input = Vector2.ZERO
	await frames(30)
	_ask(TWERK)
	news.clear()
	await frames(50)
	equal("dururken sürer", news, [])
	body.move_input = Vector2(0.0, -1.0)
	await frames(20)
	equal("yürüyünce biter", news, [[7, &""]])

func test_jumping_ends_whole_body_ones() -> void:
	_ask(TWERK)
	await frames(50)
	body.wants_jump = true
	await frames(5)
	equal("zıplayınca biter", news, [[7, TWERK], [7, &""]])

## Uzaktaki oyuncu durup hemen istediğinde host onu hâlâ yürüyor görür; hareket daha başlamadan bitmemeli.
func test_late_picture_of_a_stopped_body_does_not_end_it() -> void:
	body.move_input = Vector2(0.0, -1.0)
	await frames(30)
	_ask(TWERK)
	await frames(6)
	body.move_input = Vector2.ZERO
	await frames(60)
	equal("durduktan sonra sürer", news, [[7, TWERK]])

func test_day_end_clears_everything() -> void:
	_ask(TWERK)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	equal("soygun bitince biter", news, [[7, TWERK], [7, &""]])
	_ask(FINGER)
	equal("sonuç ekranında yapılamaz", news.size(), 2)
	_load(&"ITEM_CLOCK")
	EventBus.hide_entered.emit(3, 7)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 2)
	equal("yeni güne serbest başlar", rules.blocker(body), &"")

func test_leaving_player_is_forgotten() -> void:
	_ask(TWERK)
	EventBus.player_left.emit(7)
	body.free()
	await frames(2)
	equal("giden için haber çıkmaz", news, [[7, TWERK]])
