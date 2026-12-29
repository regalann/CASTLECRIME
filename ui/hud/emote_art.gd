class_name EmoteArt
extends RefCounted
## Emote'ların çarktaki küçük resimleri. Hareketi yapan yerel oyuncudur: kazağı ve şapkası kendisininkidir.
## Ölçü birimi resmin yarıçapıdır, yukarısı artıdır. time ilerledikçe resim kıpırdar.

const _GLOVE := UiPalette.CHARCOAL
const _THUMB := Color("77748a")     # yumruğun arasından çıkan başparmak ayırt edilsin
const _EDGE := 3.0


static func draw(item: CanvasItem, emote: StringName, middle: Vector2, radius: float, who: CrewBook.Member, time := 0.0) -> void:
	var at := Transform2D(0.0, Vector2(radius, -radius), 0.0, middle)
	var ink := Ink.new(_EDGE)
	var wave := sin(time * 9.0)
	match emote:
		&"middle_finger":
			_fist(item, ink, at * Transform2D(0.06 * wave, Vector2(0.0, -0.08)), who, 1)
		&"nose_thumb":
			_nose_thumb(item, ink, at, who, wave)
		&"twerk":
			_twerk(item, ink, at, who, wave)
		&"fig":
			_fig(item, ink, at * Transform2D(0.08 * wave, Vector2(0.0, 0.04)), who)
		&"chicken":
			_chicken(item, ink, at, who, wave)
		&"slow_clap":
			_slow_clap(item, ink, at, who, absf(sin(time * 4.0)))
		&"loser":
			_loser(item, ink, at, who, wave)
		&"come_on":
			_come_on(item, ink, at, who, 0.5 + 0.5 * wave)


## Elin sırtı, parmaklar kapalı; up numaralı parmak havada (-1: hiçbiri).
static func _fist(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, up := -1) -> void:
	_sleeve(item, ink, at, Vector2(0.0, -0.98), Vector2(0.0, -0.44), 0.27, who)
	if up >= 0:
		_finger(item, ink, at, Vector2(-0.285 + up * 0.19, 0.0), Vector2(-0.285 + up * 0.19, 0.80), 0.115)
	ink.shape(at * PackedVector2Array([Vector2(-0.28, -0.52), Vector2(0.28, -0.52), Vector2(0.40, -0.10),
		Vector2(0.38, 0.12), Vector2(-0.38, 0.12), Vector2(-0.40, -0.10)]), _GLOVE)
	ink.flush(item)
	for i in 4:
		if i != up:
			_finger(item, ink, at, Vector2(-0.285 + i * 0.19, -0.06), Vector2(-0.285 + i * 0.19, 0.17), 0.098)
	_finger(item, ink, at, Vector2(-0.36, -0.30), Vector2(-0.02, -0.20), 0.10)


## Başparmak işaret ile orta parmağın arasından çıkar.
static func _fig(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member) -> void:
	_sleeve(item, ink, at, Vector2(0.0, -0.98), Vector2(0.0, -0.44), 0.27, who)
	ink.shape(at * PackedVector2Array([Vector2(-0.28, -0.52), Vector2(0.28, -0.52), Vector2(0.42, -0.10),
		Vector2(0.40, 0.30), Vector2(-0.40, 0.30), Vector2(-0.42, -0.10)]), _GLOVE)
	ink.flush(item)
	for i in 4:
		_finger(item, ink, at, Vector2(-0.31 + i * 0.207, 0.40), Vector2(-0.31 + i * 0.207, -0.14), 0.108)
	_finger(item, ink, at, Vector2(-0.105, 0.22), Vector2(-0.105, 0.70), 0.11, _THUMB)


static func _nose_thumb(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, wave: float) -> void:
	var scale_by := at.get_scale().x
	var chin := Vector2(-0.30, -0.62)
	ThiefFigure.head(ink, at * chin, scale_by * 2.15, who.hat, 1.0, Vector2(1.0, 0.0))
	ink.flush(item)
	_finger(item, ink, at, chin + Vector2(0.02, 0.14), chin + Vector2(0.05, -0.12 - 0.04 * wave), 0.085, UiPalette.SHOE)
	var palm := Vector2(0.42, -0.24)
	_sleeve(item, ink, at, Vector2(0.62, -0.96), palm + Vector2(0.04, -0.14), 0.17, who)
	for i in 4:
		var angle := deg_to_rad(88.0 - i * 34.0 + wave * 9.0 * (1.0 if i % 2 == 0 else -1.0))
		_finger(item, ink, at, palm, palm + Vector2.from_angle(angle) * 0.44, 0.075)
	_finger(item, ink, at, palm, chin + Vector2(0.10, 0.36), 0.08)
	ink.disc(at * palm, Vector2.ONE * 0.18 * scale_by, _GLOVE, 8, false)
	ink.flush(item)


## Yandan: öne eğilmiş, elleri dizinde; sallandığını çizgiler anlatır.
static func _twerk(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, wave: float) -> void:
	var jersey := CrewBook.color(who.slot)
	var hips := Vector2(-0.36, -0.10 + 0.07 * wave)
	var chest := Vector2(0.20, 0.10)
	var knee := Vector2(0.10, -0.46)
	var foot := Vector2(-0.14, -0.86)
	_limb(ink, at, hips, knee, 0.15, ThiefFigure.TROUSERS)
	_limb(ink, at, knee, foot, 0.12, ThiefFigure.TROUSERS)
	ink.shape(at * PackedVector2Array([foot + Vector2(-0.14, -0.08), foot + Vector2(0.28, -0.08),
		foot + Vector2(0.24, 0.06), foot + Vector2(-0.12, 0.10)]), UiPalette.SHOE)
	ink.flush(item)
	ink.disc(at * hips, Vector2(0.23, 0.22) * at.get_scale().x, ThiefFigure.TROUSERS, 8)
	for i in 4:
		_limb(ink, at, hips.lerp(chest, 0.22 + i * 0.22), hips.lerp(chest, 0.44 + i * 0.22), 0.22,
			jersey if i % 2 == 0 else UiPalette.CREAM)
	ink.flush(item)
	_limb(ink, at, chest + Vector2(0.02, -0.04), knee + Vector2(0.10, 0.10), 0.08, jersey)
	ink.disc(at * (knee + Vector2(0.10, 0.06)), Vector2.ONE * 0.10 * at.get_scale().x, _GLOVE, 6)
	ink.flush(item)
	ThiefFigure.head(ink, at * Vector2(0.50, 0.04), at.get_scale().x * 1.25, who.hat, 0.8, Vector2(-1.0, 0.0))
	for side: float in [-1.0, 1.0]:
		_limb(ink, at, hips + Vector2(-0.34, side * 0.16), hips + Vector2(-0.46, side * 0.26), 0.035, UiPalette.CREAM)
	_limb(ink, at, hips + Vector2(-0.38, 0.0), hips + Vector2(-0.54, 0.0), 0.035, UiPalette.CREAM)
	ink.flush(item)


## Elleri koltuk altında, dirsekleri kanat gibi çırpar.
static func _chicken(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, wave: float) -> void:
	var jersey := CrewBook.color(who.slot)
	for side: float in [-1.0, 1.0]:
		ink.shape(at * PackedVector2Array([Vector2(side * 0.05, -0.98), Vector2(side * 0.27, -0.98),
			Vector2(side * 0.29, -0.66), Vector2(side * 0.03, -0.66)]), ThiefFigure.TROUSERS)
		var elbow := Vector2(side * 0.82, -0.24 + 0.20 * wave)
		ink.shape(at * PackedVector2Array([Vector2(side * 0.20, -0.02), elbow + Vector2(0.0, 0.10), elbow + Vector2(0.0, -0.08),
			Vector2(side * 0.24, -0.46)]), jersey)
		ink.shape(at * PackedVector2Array([Vector2(side * 0.40, -0.09).lerp(elbow, 0.1), elbow.lerp(Vector2(side * 0.40, -0.09), 0.45) + Vector2(0.0, 0.03),
			elbow.lerp(Vector2(side * 0.42, -0.36), 0.45), Vector2(side * 0.42, -0.36)]), UiPalette.CREAM, false)
	for i in 4:
		ink.box((at * Rect2(-0.29, -0.68 + i * 0.17, 0.58, 0.17)).abs(), jersey if i % 2 == 1 else UiPalette.CREAM)
	ink.flush(item)
	for side: float in [-1.0, 1.0]:
		ink.disc(at * Vector2(side * 0.27, -0.26), Vector2.ONE * 0.10 * at.get_scale().x, _GLOVE, 6)
		# Uçuşan tüyler
		var feather := Vector2(side * 0.72, 0.36 - 0.10 * wave * side)
		_limb(ink, at, feather, feather + Vector2(side * 0.14, 0.12), 0.05, UiPalette.WHITE)
	ThiefFigure.head(ink, at * Vector2(0.05 * wave, -0.04), at.get_scale().x * 1.7, who.hat, 0.5 + 0.5 * wave, Vector2(wave, 0.0))
	ink.flush(item)


static func _slow_clap(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, open: float) -> void:
	for side: float in [-1.0, 1.0]:
		var place := at * Transform2D(side * 0.34, Vector2(side * (0.16 + 0.18 * open), -0.06))
		_sleeve(item, ink, place, Vector2(side * 0.08, -0.98), Vector2(side * 0.06, -0.40), 0.20, who)
		for i in 3:
			_finger(item, ink, place, Vector2(side * (0.16 - i * 0.05), 0.0), Vector2(side * (0.24 - i * 0.11), 0.46 + 0.05 * i), 0.085)
		ink.shape(place * PackedVector2Array([Vector2(side * -0.06, -0.44), Vector2(side * 0.18, -0.44),
			Vector2(side * 0.26, 0.10), Vector2(side * -0.06, 0.10)]), _GLOVE)
		ink.flush(item)
		_finger(item, ink, place, Vector2(side * 0.10, -0.22), Vector2(side * 0.26, 0.10), 0.075)
	for i in 3:
		var way := Vector2.from_angle(deg_to_rad(55.0 + i * 35.0))
		_limb(ink, at, Vector2(0.0, 0.18) + way * 0.52, Vector2(0.0, 0.18) + way * 0.72, 0.035, UiPalette.WHITE)
	ink.flush(item)


## Alnında L: işaret parmağı yukarı, başparmak yana. Eldiven şapkaya karışmasın diye konturu açık renktir.
static func _loser(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, wave: float) -> void:
	var chin := Vector2(-0.10, -0.92)
	ThiefFigure.head(ink, at * chin, at.get_scale().x * 2.35, who.hat, 0.9, Vector2(0.0, -0.4))
	ink.flush(item)
	var hand := chin + Vector2(0.14 + 0.03 * wave, 0.90)
	_sleeve(item, ink, at, Vector2(0.96, -0.80), hand + Vector2(0.24, -0.16), 0.15, who)
	ink.edge_color = UiPalette.WHITE
	_limb(ink, at, hand + Vector2(0.02, 0.0), hand + Vector2(0.02, 0.72), 0.10, _GLOVE)
	_limb(ink, at, hand + Vector2(0.0, -0.05), hand + Vector2(-0.58, -0.05), 0.10, _GLOVE)
	ink.shape(at * PackedVector2Array([hand + Vector2(-0.08, -0.15), hand + Vector2(0.22, -0.22),
		hand + Vector2(0.32, 0.02), hand + Vector2(0.24, 0.18), hand + Vector2(-0.08, 0.14)]), _GLOVE)
	ink.flush(item)
	ink.edge_color = UiPalette.INK


## Avucu yukarıda, parmaklarını kendine çeker.
static func _come_on(item: CanvasItem, ink: Ink, at: Transform2D, who: CrewBook.Member, curl: float) -> void:
	_sleeve(item, ink, at, Vector2(-0.96, -0.56), Vector2(-0.40, -0.36), 0.22, who)
	for i in 4:
		var root := Vector2(0.20 + i * 0.03, -0.16 - i * 0.10)
		var knuckle := root + Vector2.from_angle(deg_to_rad(10.0 + 25.0 * curl)) * 0.30
		var tip := knuckle + Vector2.from_angle(deg_to_rad(75.0 + 70.0 * curl)) * 0.32
		_limb(ink, at, root, knuckle, 0.09, _GLOVE)
		_limb(ink, at, knuckle, tip, 0.085, _GLOVE)
		ink.disc(at * knuckle, Vector2.ONE * 0.09 * at.get_scale().x, _GLOVE, 6)
		ink.flush(item)
	ink.shape(at * PackedVector2Array([Vector2(-0.46, -0.50), Vector2(0.22, -0.56), Vector2(0.32, -0.36),
		Vector2(0.24, -0.08), Vector2(-0.38, -0.16)]), _GLOVE)
	ink.flush(item)
	_finger(item, ink, at, Vector2(-0.22, -0.22), Vector2(-0.06, 0.16), 0.09)
	# Kendine doğru ok
	var arrow := PackedVector2Array()
	for i in 5:
		arrow.append(Vector2(-0.06, 0.24) + Vector2.from_angle(deg_to_rad(20.0 + i * 32.0)) * Vector2(0.52, 0.46))
	for i in 4:
		_limb(ink, at, arrow[i], arrow[i + 1], 0.045, UiPalette.WHITE)
	ink.shape(at * PackedVector2Array([arrow[4] + Vector2(-0.16, 0.05), arrow[4] + Vector2(0.17, 0.05), arrow[4] + Vector2(-0.02, -0.20)]),
		UiPalette.WHITE)
	ink.flush(item)


## Çizgili kazağın kolu; bileği to noktasındadır.
static func _sleeve(item: CanvasItem, ink: Ink, at: Transform2D, from: Vector2, to: Vector2, wide: float, who: CrewBook.Member) -> void:
	for i in 3:
		_limb(ink, at, from.lerp(to, i / 3.0), from.lerp(to, (i + 1) / 3.0), wide, UiPalette.CREAM if i == 1 else CrewBook.color(who.slot))
	ink.flush(item)


static func _finger(item: CanvasItem, ink: Ink, at: Transform2D, from: Vector2, to: Vector2, wide: float, color := _GLOVE) -> void:
	var way := (to - from).normalized()
	var side := way.orthogonal() * wide
	ink.shape(at * PackedVector2Array([from - side * 0.8 - way * wide * 0.5, from + side * 0.8 - way * wide * 0.5, from + side,
		to + side * 0.95 - way * wide * 0.4, to + side * 0.5, to - side * 0.5, to - side * 0.95 - way * wide * 0.4, from - side]), color)
	ink.flush(item)


static func _limb(ink: Ink, at: Transform2D, from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * wide
	ink.shape(at * PackedVector2Array([from - side, from + side, to + side, to - side]), color)
