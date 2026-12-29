class_name MenuView
extends StageScreen
## Ana menünün arkasındaki sahne (`NightWatch`). Arayüz menüyü açınca `raise()`, kapatınca `lower()` çağırır. Sahne
## ekran kartında bir kez çizilene kadar `visible` kapalıdır, arayüz o sırada kendi duvarını çizer; oyun sahneyi
## beklemeden açılır, takılırsa duvarın arkasında takılır.

const GROUP := &"menu_view"
const PATIENCE := 3        # kare, menü önce ekrana gelsin
const WARM_UP := 3         # kare, sahne duvarın arkasında çizilir
const HEIGHTS: Array[float] = [1.85, 1.2, 2.4, 0.8, 1.6]

static var _last := 0      # son gösterilen gün; art arda aynı şato gelmez

var _asked := 0            # her açma ve kapamada artar; bekleyen eski istek bununla anlaşılır

func _ready() -> void:
	super()
	layer = -1
	add_to_group(GROUP)
	EventBus.session_started.connect(lower)

func raise() -> void:
	if stage:
		return
	_asked += 1
	if not await _frames_pass(PATIENCE):
		return
	show_castle(_next_day())
	hide()
	if await _frames_pass(WARM_UP):
		get_viewport().disable_3d = true
		show()

func lower() -> void:
	_asked += 1
	close()

## Bu kadar kare bekler; arada menü kapandıysa false döner.
func _frames_pass(count: int) -> bool:
	var asked := _asked
	for i in count:
		await get_tree().process_frame
		if not is_inside_tree() or asked != _asked:
			return false
	return true

static func _next_day() -> int:
	var day := randi_range(1, Castles.count() - 1)
	_last = day + int(day >= _last and _last > 0)
	return _last

func show_castle(day: int) -> void:
	var crew: Array[FinaleStage.Actor] = []
	for i in HEIGHTS.size():
		crew.append(FinaleStage.Actor.make(i, i, HEIGHTS[i]))
	var watch := NightWatch.new()
	watch.day = day
	open(watch, null, CastleThemes.for_day(day), crew)
