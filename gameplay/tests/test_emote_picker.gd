extends TestCase
## Çarkın seçimi: açılması, dilimler, bırakma, tıklama, kısa dokunuş.

var picker: EmotePicker
var news: Array = []

func before_each() -> void:
	picker = EmotePicker.new()
	news.clear()
	EventBus.emote_wheel_changed.connect(_on_changed)

func after_each() -> void:
	EventBus.emote_wheel_changed.disconnect(_on_changed)

func _on_changed(open: bool, pick: int) -> void:
	news.append([open, pick])

func _open() -> void:
	picker.press()
	picker.hold(EmotePicker.OPEN_AFTER)

func test_slices_start_at_the_top_and_go_clockwise() -> void:
	var count := Emotes.ALL.size()
	for i in count:
		for off: float in [-0.45, 0.0, 0.45]:
			var angle := (i + off) * TAU / count
			equal("%d numaranın %.2f dilim yanı" % [i, off], EmotePicker.slice_at(Vector2(sin(angle), -cos(angle))), i)
	equal("yukarı", EmotePicker.slice_at(Vector2.UP), 0)
	equal("sağ, tepeden çeyrek tur", EmotePicker.slice_at(Vector2.RIGHT), 2)
	equal("ortadaki boşluk", EmotePicker.slice_at(Vector2.RIGHT * EmotePicker.CENTER * 0.9), -1)

func test_holding_opens_and_letting_go_picks() -> void:
	picker.press()
	picker.hold(EmotePicker.OPEN_AFTER * 0.5)
	equal("hemen açılmaz", news, [])
	picker.hold(EmotePicker.OPEN_AFTER * 0.5)
	equal("basılı tutunca açılır", news, [[true, -1]])
	picker.move(Vector2(20.0, 0.0))
	equal("ortadayken seçim yok", picker.pick, -1)
	picker.move(Vector2(60.0, 0.0))
	picker.move(Vector2(1.0, 0.0))
	equal("sağdaki seçili, her karede yeniden duyurulmaz", news, [[true, -1], [true, 2]])
	equal("bırakınca seçilen", picker.release(), Emotes.ALL[2])
	equal("çark kapanır", news.back(), [false, -1])

func test_mouse_does_not_run_away() -> void:
	_open()
	picker.move(Vector2(0.0, -5000.0))
	equal("çok yukarı", picker.pick, 0)
	picker.move(Vector2(0.0, EmotePicker.REACH * 1.5))
	equal("bir buçuk çark boyu inince alttaki", picker.pick, 4)

func test_letting_go_in_the_middle_gives_up() -> void:
	_open()
	picker.move(Vector2(0.0, 90.0))
	picker.move(Vector2(0.0, -80.0))
	equal("ortada bırakınca hiçbiri", picker.release(), &"")

func test_stick_keeps_the_pick_when_it_springs_back() -> void:
	_open()
	picker.push_stick(Vector2(0.0, 1.0))
	picker.push_stick(Vector2(0.1, 0.1))
	equal("çubuk ortaya dönünce seçim kalır", picker.release(), Emotes.ALL[4])

func test_tap_repeats_the_last_one() -> void:
	picker.press()
	equal("ilk dokunuş ilk hareketi yapar", picker.release(), Emotes.ALL[0])
	_open()
	picker.move(Vector2(-90.0, 0.0))
	equal("soldaki", picker.release(), Emotes.ALL[6])
	news.clear()
	picker.press()
	picker.hold(0.1)
	equal("dokunuş sonuncuyu tekrarlar", picker.release(), Emotes.ALL[6])
	_open()
	picker.release()
	picker.press()
	equal("vazgeçmek sonuncuyu unutturmaz", picker.release(), Emotes.ALL[6])
	check("dokunuş çarkı göstermez", news.count([true, -1]) == 1)

func test_click_picks_once() -> void:
	_open()
	picker.move(Vector2(0.0, -90.0))
	equal("tıklayınca seçilen", picker.click(), Emotes.ALL[0])
	check("kapanır", not picker.is_open())
	picker.hold(1.0)
	check("tuş basılıyken yeniden açılmaz", not picker.is_open())
	equal("tuşu bırakmak ikinci kez yapmaz", picker.release(), &"")

func test_cancel_closes_quietly() -> void:
	_open()
	picker.move(Vector2(90.0, 0.0))
	picker.cancel()
	equal("kapandı", news.back(), [false, -1])
	equal("sonradan bırakmak bir şey yapmaz", picker.release(), &"")
	news.clear()
	picker.cancel()
	equal("kapalı çark haber vermez", news, [])
