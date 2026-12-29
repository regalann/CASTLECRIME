class_name TravelScreen
extends Control
## Üsten çıkıldı, şato kuruluyor: ekip kamyonetin damında yola koyulur. Herkes kurunca soygun kendiliğinden başlar.
## Yolun sahnesi (visuals/finale/) açıksa yalnızca yazılar onun üstüne düşer; yoksa yol burada çizilir.

const FLOOR := 250.0       # yolun ekranın tabanından yüksekliği
const _SPEED := 420.0      # piksel/sn
const _SWAY := 6.0         # % harf boyu; kamyonet sallandıkça şatonun adı da dalgalanır
const _BODY := Color("2c2a4a")
const _HILLS: Array[Color] = [Color("2f1c3b"), Color("26193a")]

var crew := CrewRow.new()
## Arkada yolun sahnesi oynuyor: gece, kamyonet ve ekip orada.
var over_scene := false:
	set(value):
		over_scene = value
		crew.visible = not value
		_van.visible = not value
		queue_redraw()

var _day := 1
var _time := 0.0
var _name := Springs.new(24, 0.0)
var _note := StretchStyle.small()
var _big := StretchStyle.big(UiPalette.GOLD)
var _van := Control.new()


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	material = StretchType.material()
	visible = false
	_name.damping = 11.0
	crew.per_metre = 78.0
	crew.giant = 3.4
	crew.spacing = 96.0
	add_child(crew)
	# Kamyonet ekibin önünde: ayakları damın arkasında kalır.
	_van.mouse_filter = MOUSE_FILTER_IGNORE
	_van.material = material
	_van.draw.connect(_draw_van)
	add_child(_van)


func setup(book: CrewBook) -> void:
	crew.setup(book)


func play(day: int) -> void:
	if visible and _day == day:
		return
	_day = day
	_time = 0.0
	# Şato kurulurken oyun birkaç saniye donar; donan ilk görüntüde ad okunmalı.
	_name.reset(24, 84.0)
	_name.goal.fill(100.0)
	visible = true


func stop() -> void:
	visible = false


func _process(delta: float) -> void:
	if not visible:
		return
	if not UiSettings.reduce_motion:
		_time += delta
		for i in _name.goal.size():
			_name.goal[i] = 100.0 + sin(_time * 5.0 - i * 0.7) * _SWAY
	_name.step(delta)
	queue_redraw()
	if over_scene:
		return
	var bump := absf(sin(_time * 7.0)) * 5.0
	_van.position = Vector2(size.x * 0.5, size.y - FLOOR - bump)
	var wide := crew.spacing * maxi(crew.book.members.size() if crew.book else 1, 1)
	crew.size = Vector2(wide + 16.0, 400.0)
	crew.position = Vector2(size.x * 0.5 - 60.0 - wide * 0.5, size.y - FLOOR - 246.0 - crew.size.y - bump)
	_van.queue_redraw()


func _draw() -> void:
	if not over_scene:
		_draw_road()
	var castle := StretchType.upper(UiText.title("CASTLE_" + String(Castles.for_day(_day).id).to_upper()))
	var x := size.x * 0.5
	StretchType.draw_centered(self, StretchType.upper(tr(&"TRAVEL_TO")), Vector2(x, size.y - 112.0), 30.0, _note)
	StretchType.draw_centered(self, castle, Vector2(x, size.y - 40.0), 56.0, _big, _name.value)


func _draw_road() -> void:
	var road := size.y - FLOOR
	Ink.triangles(self, [Vector2.ZERO, Vector2(size.x, 0), size, Vector2.ZERO, size, Vector2(0, size.y)], [UiPalette.DARK])
	var ink := Ink.new(0.0)
	ink.disc(Vector2(size.x * 0.82, 230.0), Vector2.ONE * 74.0, UiPalette.CREAM_DIM, 10, false)
	# Uzaktaki tepeler ağaçlardan yavaş kayar
	for layer in 2:
		var step := 420.0 - layer * 130.0
		var shift := fposmod(-_time * _SPEED * (0.10 + 0.22 * layer), step)
		var count := ceili(size.x / step) + 2
		for i in count:
			var x := (i - 1) * step + shift
			if layer == 0:
				ink.shape([Vector2(x - 330.0, road), Vector2(x - 120.0, road - 190.0), Vector2(x + 90.0, road - 220.0), Vector2(x + 330.0, road)], _HILLS[0], false)
			else:
				ink.box(Rect2(x - 9.0, road - 130.0, 18.0, 130.0), _HILLS[1], 0.0, false)
				ink.disc(Vector2(x, road - 180.0), Vector2(92.0, 78.0), _HILLS[1], 7, false)
	ink.box(Rect2(0, road, size.x, FLOOR), UiPalette.WOOD_DARK, 0.0, false)
	ink.box(Rect2(0, road, size.x, 12.0), UiPalette.WOOD, 0.0, false)
	var dash := 260.0
	for i in ceili(size.x / dash) + 2:
		ink.box(Rect2((i - 1) * dash + fposmod(-_time * _SPEED, dash), road + 62.0, 120.0, 12.0), UiPalette.WOOD, 0.0, false)
	ink.flush(self)


## Başlangıç noktası tekerleklerin arasında, yolun üstünde.
func _draw_van() -> void:
	var ink := Ink.new(5.0)
	ink.box(Rect2(-330, -262, 440, 222), _BODY, 14.0)
	ink.shape([Vector2(106, -250), Vector2(222, -250), Vector2(262, -140), Vector2(262, -40), Vector2(106, -40)], _BODY)
	ink.shape([Vector2(262, -132), Vector2(340, -118), Vector2(352, -40), Vector2(262, -40)], _BODY)
	ink.flush(_van)
	ink.box(Rect2(-326, -126, 432, 14), UiPalette.GOLD, 0.0, false)
	ink.shape([Vector2(128, -230), Vector2(210, -230), Vector2(240, -146), Vector2(128, -146)], UiPalette.CALM)
	ink.box(Rect2(-300, -230, 62, 66), UiPalette.CALM, 4.0)
	ink.box(Rect2(338, -108, 20, 28), UiPalette.FLAME[2], 4.0)
	ink.flush(_van)
	for reach: float in [420.0, 900.0]:
		Ink.triangles(_van, [Vector2(358, -102), Vector2(358 + reach, -102 - reach * 0.17), Vector2(358 + reach, 0),
			Vector2(358, -102), Vector2(358 + reach, 0), Vector2(358, -84)], [Color(UiPalette.FLAME[2], 0.10)])
	for x: float in [-222.0, 226.0]:
		ink.disc(Vector2(x, -44), Vector2.ONE * 54.0, UiPalette.CHARCOAL, 12)
		ink.disc(Vector2(x, -44), Vector2.ONE * 28.0, UiPalette.CREAM_DIM, 8, false)
		for i in 3:
			var spoke := Vector2.from_angle(_time * 7.0 + i * TAU / 3.0)
			var side := spoke.orthogonal() * 4.0
			ink.shape([Vector2(x, -44) - side, Vector2(x, -44) + side, Vector2(x, -44) + spoke * 26.0 + side, Vector2(x, -44) + spoke * 26.0 - side],
				UiPalette.CHARCOAL, false)
	ink.flush(_van)
