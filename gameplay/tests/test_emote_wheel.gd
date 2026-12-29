extends TestCase
## Çarkın seçimi: açılması, dilimler, bırakma, tıklama, kısa dokunuş.

var wheel: EmoteWheel
var news: Array = []

func before_each() -> void:
	wheel = EmoteWheel.new()
	news.clear()
	EventBus.emote_wheel_changed.connect(_on_changed)

func after_each() -> void:
	EventBus.emote_wheel_changed.disconnect(_on_changed)

func _on_changed(open: bool, pick: int) -> void:
	news.append([open, pick])

func _open() -> void:
	wheel.press()
	wheel.hold(EmoteWheel.OPEN_AFTER)

func test_slices_start_at_the_top_and_go_clockwise() -> void:
	var count := Emotes.ALL.size()
	for i in count:
		for off: float in [-0.45, 0.0, 0.45]:
			var angle := (i + off) * TAU / count
			equal("%d numaranın %.2f dilim yanı" % [i, off], EmoteWheel.slice_at(Vector2(sin(angle), -cos(angle))), i)
	equal("yukarı", EmoteWheel.slice_at(Vector2.UP), 0)
	equal("sağ, tepeden çeyrek tur", EmoteWheel.slice_at(Vector2.RIGHT), 2)
	equal("ortadaki boşluk", EmoteWheel.slice_at(Vector2.RIGHT * EmoteWheel.CENTER * 0.9), -1)

func test_holding_opens_and_letting_go_picks() -> void:
	wheel.press()
	wheel.hold(EmoteWheel.OPEN_AFTER * 0.5)
	equal("hemen açılmaz", news, [])
	wheel.hold(EmoteWheel.OPEN_AFTER * 0.5)
	equal("basılı tutunca açılır", news, [[true, -1]])
	wheel.move(Vector2(20.0, 0.0))
	equal("ortadayken seçim yok", wheel.pick, -1)
	wheel.move(Vector2(60.0, 0.0))
	wheel.move(Vector2(1.0, 0.0))
	equal("sağdaki seçili, her karede yeniden duyurulmaz", news, [[true, -1], [true, 2]])
	equal("bırakınca seçilen", wheel.release(), Emotes.ALL[2])
	equal("çark kapanır", news.back(), [false, -1])

func test_mouse_does_not_run_away() -> void:
	_open()
	wheel.move(Vector2(0.0, -5000.0))
	equal("çok yukarı", wheel.pick, 0)
	wheel.move(Vector2(0.0, EmoteWheel.REACH * 1.5))
	equal("bir buçuk çark boyu inince alttaki", wheel.pick, 4)

func test_letting_go_in_the_middle_gives_up() -> void:
	_open()
	wheel.move(Vector2(0.0, 90.0))
	wheel.move(Vector2(0.0, -80.0))
	equal("ortada bırakınca hiçbiri", wheel.release(), &"")

func test_stick_keeps_the_pick_when_it_springs_back() -> void:
	_open()
	wheel.push_stick(Vector2(0.0, 1.0))
	wheel.push_stick(Vector2(0.1, 0.1))
	equal("çubuk ortaya dönünce seçim kalır", wheel.release(), Emotes.ALL[4])

func test_tap_repeats_the_last_one() -> void:
	wheel.press()
	equal("ilk dokunuş ilk hareketi yapar", wheel.release(), Emotes.ALL[0])
	_open()
	wheel.move(Vector2(-90.0, 0.0))
	equal("soldaki", wheel.release(), Emotes.ALL[6])
	news.clear()
	wheel.press()
	wheel.hold(0.1)
	equal("dokunuş sonuncuyu tekrarlar", wheel.release(), Emotes.ALL[6])
	_open()
	wheel.release()
	wheel.press()
	equal("vazgeçmek sonuncuyu unutturmaz", wheel.release(), Emotes.ALL[6])
	check("dokunuş çarkı göstermez", news.count([true, -1]) == 1)

func test_click_picks_once() -> void:
	_open()
	wheel.move(Vector2(0.0, -90.0))
	equal("tıklayınca seçilen", wheel.click(), Emotes.ALL[0])
	check("kapanır", not wheel.is_open())
	wheel.hold(1.0)
	check("tuş basılıyken yeniden açılmaz", not wheel.is_open())
	equal("tuşu bırakmak ikinci kez yapmaz", wheel.release(), &"")

func test_cancel_closes_quietly() -> void:
	_open()
	wheel.move(Vector2(90.0, 0.0))
	wheel.cancel()
	equal("kapandı", news.back(), [false, -1])
	equal("sonradan bırakmak bir şey yapmaz", wheel.release(), &"")
	news.clear()
	wheel.cancel()
	equal("kapalı çark haber vermez", news, [])
