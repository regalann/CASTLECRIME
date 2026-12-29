class_name CrewRow
extends Control
## Ekip, ekranın tabanında yan yana dikilir. 1,00-2,70 m arası gerçek oranındadır; cücenin kazağı görünsün,
## dev ekranı kaplamasın diye uçlar sıkışır ve oralarda metre herkes için yazılır.
## Lobi aynı satırı büyük çizer.

## 0,50 m'lik cüce bu boyda çizilir.
const DWARF := 0.70

@export var per_metre := 82.0
@export var spacing := 94.0
## 7,25 m'lik dev bu boyda çizilir.
@export var giant := 4.40
@export var name_size := 20.0
## Lobide herkesin boyu ve hazır işareti yazılır.
@export var lobby := false

var book: CrewBook

var _heights: Dictionary[int, Springs] = {}
var _time := 0.0
var _name := StretchStyle.small()
var _mine := StretchStyle.big()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_mine.edge_width = 4.0


func setup(crew: CrewBook) -> void:
	book = crew
	book.changed.connect(_on_changed)
	_on_changed()


func _on_changed() -> void:
	for member in book.members:
		if not _heights.has(member.peer_id):
			_heights[member.peer_id] = Springs.new(1, member.height)
		_heights[member.peer_id].goal[0] = member.height
	queue_redraw()


func _process(delta: float) -> void:
	if book == null or not is_visible_in_tree():
		return
	_time += delta
	var moving := false
	for id in _heights:
		moving = _heights[id].step(delta) or moving
	if moving or not UiSettings.reduce_motion:
		queue_redraw()


func _draw() -> void:
	if book == null:
		return
	var floor_y := size.y - 14.0
	var ink := Ink.new(maxf(3.0, per_metre * 0.024))
	var x := spacing * 0.5 + 8.0
	if lobby:
		x = size.x * 0.5 - spacing * (Tuning.MAX_PLAYERS - 1) * 0.5
	for member in book.members:
		_draw_member(ink, member, Vector2(x, floor_y))
		x += spacing
	if lobby:
		for i in range(book.members.size(), Tuning.MAX_PLAYERS):
			_draw_empty(Vector2(x, floor_y))
			x += spacing


func shown_height(height: float) -> float:
	return HeightRules.curve(height, [DWARF, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, giant])


func _draw_member(ink: Ink, member: CrewBook.Member, foot: Vector2) -> void:
	var height := _heights[member.peer_id].value[0]
	var shown := shown_height(height)
	var seed := member.peer_id % 17
	var mouth := 0.0
	if member.talking:
		# Kısalan hızlı ve ince, uzayan ağır ve kalın konuşur
		mouth = 0.35 + 0.65 * absf(sin(_time * 9.0 * HeightRules.voice_pitch(height)))
	var look := Vector2(roundf(sin(_time * 0.7 + seed)), 0.0)
	var blink := fmod(_time + seed * 0.9, 4.3) < 0.13 and not UiSettings.reduce_motion
	var top := foot.y - (shown + _hat_height(member.hat)) * per_metre
	if member.hidden:
		_draw_hidden(ink, member, foot, look, blink)
		top = foot.y - (0.82 + _hat_height(member.hat)) * per_metre
	else:
		if member.grabbed and not UiSettings.reduce_motion:
			foot.x += sin(_time * 40.0) * 0.03 * per_metre
		ThiefFigure.draw(ink, foot, per_metre, shown, member.slot, member.hat, mouth, look, blink)
		ink.flush(self)
	if member.caught:
		top = minf(top, foot.y - 1.95 * per_metre)
		_draw_bars(ink, foot, foot.y - top + 0.06 * per_metre)
	if member.talking and not member.caught:
		_draw_voice(ink, foot + Vector2(0.24, -shown + 0.33) * per_metre, height)
	_draw_labels(member, foot.x, top - 10.0)
	if member.grabbed:
		_name.fill = UiPalette.ALARM
		StretchType.draw(self, "!", foot + Vector2(0.34, -shown * 0.5) * per_metre, per_metre * 0.5, _name, [130.0])


static func _hat_height(hat: int) -> float:
	return [0.15, 0.14, 0.30, 0.09, 0.22][posmod(hat, 5)]


func _draw_labels(member: CrewBook.Member, x: float, y: float) -> void:
	var me := member.peer_id == book.local_id
	_name.fill = UiPalette.CREAM if me or lobby else UiPalette.CREAM_DIM.lightened(0.25)
	var label := _fit(StretchType.upper(member.name), spacing - 8.0)
	StretchType.draw_centered(self, label, Vector2(x, y), name_size, _name)
	if lobby and member.ready:
		_draw_tick(Vector2(x + StretchType.width(label, name_size, _name) * 0.5 + 8.0, y))
	y -= name_size + 9.0
	if me or lobby or is_extreme(member.height):
		_mine.fill = CrewBook.color(member.slot).lightened(0.15)
		# Kendi boyunun yazısı da onunla birlikte hafifçe uzar
		var tall := HeightRules.curve(member.height, [80.0, 82.0, 100.0, 120.0, 140.0])
		StretchType.draw_centered(self, UiText.metres(member.height), Vector2(x, y), name_size * 1.4, _mine, [tall], [], true)


## Çizimi sıkışan boylar: cüce veya dev.
static func is_extreme(height: float) -> bool:
	return height < Tuning.HEIGHT_SMALL or height > Tuning.HEIGHT_TALL


## Hazır işareti.
func _draw_tick(at: Vector2) -> void:
	var ink := Ink.new(4.0)
	var s := name_size
	ink.shape([at + Vector2(0, -0.55) * s, at + Vector2(0.28, -0.75) * s, at + Vector2(0.62, -0.32) * s, at + Vector2(0.42, 0.0) * s], UiPalette.CREW[2])
	ink.shape([at + Vector2(0.30, -0.12) * s, at + Vector2(1.05, -1.35) * s, at + Vector2(1.38, -1.15) * s, at + Vector2(0.50, 0.08) * s], UiPalette.CREW[2])
	ink.flush(self)


func _fit(text: String, room: float) -> String:
	if StretchType.width(text, name_size, _name) <= room:
		return text
	while text.length() > 1 and StretchType.width(text + "…", name_size, _name) > room:
		text = text.left(-1)
	return text + "…"


## Sandığın arkasından bakan gözler.
func _draw_hidden(ink: Ink, member: CrewBook.Member, foot: Vector2, look: Vector2, blink: bool) -> void:
	ThiefFigure.head(ink, foot + Vector2(0, -0.42) * per_metre, per_metre, member.hat, 0.0, look, blink)
	ink.flush(self)
	var box := Rect2(foot.x - 0.38 * per_metre, foot.y - 0.56 * per_metre, 0.76 * per_metre, 0.56 * per_metre)
	ink.box(box, UiPalette.WOOD, 0.04 * per_metre)
	ink.box(Rect2(box.position + Vector2(0, 0.10) * per_metre, Vector2(box.size.x, 0.06 * per_metre)), UiPalette.CHARCOAL, 0.0, false)
	ink.box(Rect2(foot.x - 0.06 * per_metre, box.position.y + 0.08 * per_metre, 0.12 * per_metre, 0.14 * per_metre), UiPalette.GOLD)
	ink.flush(self)


func _draw_bars(ink: Ink, foot: Vector2, tall: float) -> void:
	var half := 0.42 * per_metre
	for i in 5:
		var x := foot.x - half + half * 0.5 * i
		ink.box(Rect2(x - 2.5, foot.y - tall, 5, tall), UiPalette.CALM.darkened(0.35))
	for y: float in [foot.y - tall, foot.y - 6.0]:
		ink.box(Rect2(foot.x - half - 5, y, half * 2.0 + 10, 7), UiPalette.CALM.darkened(0.35))
	ink.flush(self)


## Ağızdan çıkan ses: ince sesli kısa ve sık, kalın sesli iri çizgiler.
func _draw_voice(ink: Ink, at: Vector2, height: float) -> void:
	var deep := clampf(remap(height, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_TALL, 0.35, 1.5), 0.35, 1.5)
	for i in 3:
		var pulse := 0.6 + 0.4 * sin(_time * 14.0 / deep - i * 1.3)
		var tall := (0.07 + 0.07 * i) * per_metre * deep * pulse
		var wide := 0.045 * per_metre * (0.6 + deep * 0.5)
		ink.box(Rect2(at.x + i * wide * 1.9, at.y - tall, wide, tall * 2.0), UiPalette.CREAM)
	ink.flush(self)


func _draw_empty(foot: Vector2) -> void:
	_name.fill = UiPalette.CREAM_DIM
	StretchType.draw_centered(self, StretchType.upper(tr(&"LOBBY_EMPTY")), foot, name_size, _name, [60.0])
