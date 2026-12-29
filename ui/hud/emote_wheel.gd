class_name EmoteWheel
extends Control
## Emote çarkı: seçilen dilim uzar, yanındakiler ona boy verip kısalır. Ortadaki baş seçime bakar.
## Neyin seçildiğini kontroller söyler (EventBus.emote_wheel_changed); burada yalnızca çizilir.

const INNER := 98.0       # piksel, 1080 satırlık ekranda
const OUTER := 304.0
const NAME := 27.0         # harf boyu
const _PICKED := 116.0     # dilimin boyu, 100 normal
const _BESIDE := 93.0
const _GAP := 7.0          # iki dilim arası
const _ART := 56.0         # resmin yarıçapı
const _FACETS := 3         # dilimin dışındaki köşeler
const ONE_LINE := 128.0    # bundan geniş ad iki satıra bölünür

var book: CrewBook

var _open := false
var _pick := -1
var _time := 0.0
var _slices := Springs.new(Emotes.ALL.size())
var _look := Vector2.ZERO
var _name := StretchStyle.small()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_slices.damping = 19.0
	EventBus.emote_wheel_changed.connect(_on_changed)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _on_changed(false, -1))


func setup(crew: CrewBook) -> void:
	book = crew


func is_open() -> bool:
	return _open


## Seçili emote; yoksa boş.
func picked() -> StringName:
	return Emotes.ALL[_pick] if _open and _pick >= 0 and _pick < Emotes.ALL.size() else &""


## Dilimin yönü: tepeden başlar, saat yönünde gider.
static func direction(slice: int) -> Vector2:
	return Vector2.UP.rotated(TAU * slice / Emotes.ALL.size())


func _on_changed(open: bool, pick: int) -> void:
	if pick != _pick:
		_time = 0.0
	_open = open
	_pick = pick
	var count := Emotes.ALL.size()
	for i in count:
		var away := absi(wrapi(i - pick, -count / 2, count / 2)) if picked() != &"" else 2
		_slices.goal[i] = 0.0 if not open else _PICKED if away == 0 else _BESIDE if away == 1 else 100.0
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var look := direction(_pick) if picked() != &"" else Vector2.ZERO
	_look = _look.lerp(look, 1.0 - exp(-16.0 * delta))
	var moving := _slices.step(delta)
	if _open and not UiSettings.reduce_motion:
		_time += delta
	if moving or _open:
		queue_redraw()


func _draw() -> void:
	var grown := 0.0
	for tall in _slices.value:
		grown = maxf(grown, tall)
	if grown <= 2.0:
		return
	var k := minf(size.y / 1080.0, 1.0)
	draw_set_transform(size * 0.5, 0.0, Vector2(k, k))
	var ink := Ink.new(0.0)
	for i in Emotes.ALL.size():
		_slice(ink, i, _outer(i))
	ink.flush(self)
	var me := book.local() if book else null
	if me == null:
		me = CrewBook.Member.new()
	for i in Emotes.ALL.size():
		_content(i, me)
	var face := Ink.new(4.0)
	ThiefFigure.head(face, Vector2(0.0, 42.0) + _look * 10.0, 190.0 * minf(grown, 100.0) / 100.0, me.hat, 0.5 if picked() != &"" else 0.0,
		_look)
	face.flush(self)


func _outer(slice: int) -> float:
	return INNER + (OUTER - INNER) * _slices.value[slice] / 100.0


func _slice(ink: Ink, slice: int, outer: float) -> void:
	if outer < INNER + 4.0:
		return
	var color := UiPalette.GOLD if slice == _pick and _open else Color(UiPalette.DARK, 0.86)
	var middle := direction(slice).angle()
	var half := PI / Emotes.ALL.size()
	for i in _FACETS:
		var corners := PackedVector2Array()
		for corner: Vector2 in [Vector2(INNER, i), Vector2(outer, i), Vector2(outer, i + 1), Vector2(INNER, i + 1)]:
			var side := half - _GAP * 0.5 / corner.x
			corners.append(Vector2.from_angle(middle + lerpf(-side, side, corner.y / _FACETS)) * corner.x)
		ink.shape(corners, color, false)


## Resim ve ad. Üst dilimlerde ad resmin üstünde, ötekilerde altındadır: dilimin geniş yerine düşer.
func _content(slice: int, me: CrewBook.Member) -> void:
	var tall := _slices.value[slice]
	if tall < 30.0:
		return
	var chosen := slice == _pick and _open
	var grow := tall / 100.0
	var way := direction(slice)
	# Yandaki dilimler dışa doğru genişler; ad ve resim orada durur.
	var middle := way * (INNER + (_outer(slice) - INNER) * lerpf(0.52, 0.60, absf(way.x)))
	var lines := _lines(slice)
	var step := NAME * 1.32
	var up := way.y < -0.1
	var text_tall := step * lines.size()
	var art := middle + Vector2(0.0, text_tall * (0.5 if up else -0.5))
	var ink := Ink.new(0.0)
	ink.disc(art, Vector2.ONE * _ART * grow, UiPalette.CREAM if chosen else UiPalette.CREAM_DIM, 12, false)
	ink.flush(self)
	EmoteArt.draw(self, Emotes.ALL[slice], art, _ART * 0.92 * grow, me, _time if chosen else 0.0)
	_name.fill = UiPalette.INK if chosen else UiPalette.CREAM
	_name.edge_width = 0.0 if chosen else 3.0
	var y := art.y - _ART * grow - text_tall + step - 8.0 if up else art.y + _ART * grow + step
	for line in lines:
		StretchType.draw_centered(self, line, Vector2(art.x, y), NAME, _name, [minf(tall, 112.0)])
		y += step


## Dilime sığmayan ad boşluğundan ya da tiresinden en dengeli yerde ikiye bölünür.
func _lines(slice: int) -> PackedStringArray:
	var text := StretchType.upper(tr(Emotes.text_key(Emotes.ALL[slice])))
	var best: PackedStringArray = [text]
	var least := StretchType.width(text, NAME, _name)
	if least <= ONE_LINE:
		return best
	for i in range(1, text.length()):
		if text[i - 1] == " " or text[i - 1] == "-":
			var halves: PackedStringArray = [text.left(i).strip_edges(), text.substr(i)]
			var wide := maxf(StretchType.width(halves[0], NAME, _name), StretchType.width(halves[1], NAME, _name))
			if wide < least:
				least = wide
				best = halves
	return best
