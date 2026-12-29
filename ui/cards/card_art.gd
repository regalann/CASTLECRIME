class_name CardArt
extends RefCounted
## Üsteki oyun kâğıtları. Burada da her şey boyla ölçülür: ortadaki işaret kâğıdın sayısı kadar uzundur.
## Vale hırsızdır, kız kedidir, papaz şato sahibidir. Arkaları çizgili kazaktır.

const SIZE := Vector2(114.0, 162.0)
const RED := Color("c22f3c")
const _CUT := 11.0
const _FACES := { 11: "J", 12: "Q", 13: "K", Cards.ACE: "A" }

static var _index := StretchStyle.small()


static func ink_of(suit: int) -> Color:
	return RED if suit in [Cards.Suit.HEARTS, Cards.Suit.DIAMONDS] else UiPalette.INK


static func rank_text(card: int) -> String:
	return _FACES.get(Cards.rank(card), str(Cards.rank(card)))


## at: kâğıdın ortası. dark: 0 olağan, 1'e yaklaştıkça gölgede (şu an atılamaz).
static func draw(item: CanvasItem, card: int, at: Transform2D, dark := 0.0) -> void:
	item.draw_set_transform_matrix(at)
	var ink := Ink.new(3.5)
	var shade := func(color: Color) -> Color: return color.lerp(UiPalette.DARK, dark * 0.55)
	ink.box(Rect2(-SIZE * 0.5, SIZE), shade.call(UiPalette.CREAM), _CUT)
	ink.flush(item)
	var suit := Cards.suit(card)
	var rank := Cards.rank(card)
	var color := ink_of(suit)
	match rank:
		11:
			ThiefFigure.head(ink, Vector2(12.0, 62.0), 128.0, suit)
			ink.flush(item)
		12:
			_cat(item, Vector2(12.0, 24.0), 40.0)
		13:
			_owner(item, Vector2(12.0, 30.0), 40.0)
		Cards.ACE:
			ink.edge_width = 0.0
			ink.disc(Vector2(10.0, 24.0), Vector2(42.0, 48.0), UiPalette.GOLD, 12, false)
			pip(ink, suit, Vector2(10.0, 24.0), Vector2(27.0, 34.0), color)
			ink.flush(item)
		_:
			# 2 basık, 10 uzun
			var tall := lerpf(17.0, 52.0, (rank - 2) / 8.0)
			ink.edge_width = 0.0
			pip(ink, suit, Vector2(14.0, 66.0 - tall), Vector2(25.0, tall), color)
			ink.flush(item)
	# Köşe: elde üst üste binince de okunsun
	ink.edge_width = 0.0
	pip(ink, suit, Vector2(-SIZE.x * 0.5 + 22.0, -18.0), Vector2(11.0, 13.0), color)
	ink.flush(item)
	_index.fill = color
	_index.edge_width = 0.0
	_index.weight = StretchGlyphs.HEAVY
	var text := rank_text(card)
	var size := 34.0
	StretchType.draw(item, text, Vector2(-SIZE.x * 0.5 + maxf(22.0 - StretchType.width(text, size, _index) * 0.5, 7.0), -SIZE.y * 0.5 + 45.0), size, _index)
	if dark > 0.0:
		ink.box(Rect2(-SIZE * 0.5, SIZE), Color(UiPalette.DARK, dark * 0.45), _CUT, false)
		ink.flush(item)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)


static func draw_back(item: CanvasItem, at: Transform2D) -> void:
	item.draw_set_transform_matrix(at)
	var ink := Ink.new(3.5)
	ink.box(Rect2(-SIZE * 0.5, SIZE), UiPalette.CREAM, _CUT)
	ink.flush(item)
	ink.edge_width = 0.0
	var inner := Rect2(-SIZE * 0.5, SIZE).grow(-8.0)
	for i in 4:
		ink.box(Rect2(inner.position.x, inner.position.y + inner.size.y * (i * 2) / 7.0, inner.size.x, inner.size.y / 7.0), UiPalette.CREW[0], 0.0, false)
	ink.box(Rect2(-40.0, -17.0, 80.0, 34.0), UiPalette.INK, 12.0, false)
	for side: float in [-1.0, 1.0]:
		ink.disc(Vector2(side * 18.0, 0.0), Vector2(11.0, 12.0), UiPalette.WHITE, 8, false)
		ink.disc(Vector2(side * 18.0 + 3.0, 1.0), Vector2(5.0, 6.0), UiPalette.INK, 6, false)
	ink.flush(item)
	item.draw_set_transform_matrix(Transform2D.IDENTITY)


## Maça, kupa, karo, sinek. half: yarı en ve yarı boy; boy uzayınca işaret de uzar.
static func pip(ink: Ink, suit: int, middle: Vector2, half: Vector2, color: Color) -> void:
	var at := func(x: float, y: float) -> Vector2: return middle + Vector2(x, y) * half
	match suit:
		Cards.Suit.DIAMONDS:
			ink.shape([at.call(0.0, -1.0), at.call(0.82, 0.0), at.call(0.0, 1.0), at.call(-0.82, 0.0)], color, false)
		Cards.Suit.HEARTS:
			for side: float in [-1.0, 1.0]:
				ink.disc(at.call(side * 0.46, -0.44), Vector2(0.54, 0.54) * half, color, 10, false)
			ink.shape([at.call(-0.97, -0.26), at.call(0.0, -0.36), at.call(0.97, -0.26), at.call(0.0, 1.0)], color, false)
		Cards.Suit.SPADES:
			for side: float in [-1.0, 1.0]:
				ink.disc(at.call(side * 0.46, 0.26), Vector2(0.52, 0.46) * half, color, 10, false)
			ink.shape([at.call(-0.94, 0.12), at.call(0.0, -1.0), at.call(0.94, 0.12), at.call(0.0, 0.4)], color, false)
			ink.shape([at.call(-0.10, 0.2), at.call(0.10, 0.2), at.call(0.38, 1.0), at.call(-0.38, 1.0)], color, false)
		_:
			for spot: Vector2 in [Vector2(0.0, -0.52), Vector2(-0.50, 0.18), Vector2(0.50, 0.18)]:
				ink.disc(at.call(spot.x, spot.y), Vector2(0.48, 0.46) * half, color, 10, false)
			ink.shape([at.call(-0.16, -0.2), at.call(0.16, -0.2), at.call(0.38, 1.0), at.call(-0.38, 1.0)], color, false)


## Masanın misafiri ve kız: kuyruğuna basılmasını sevmeyen kedi.
static func _cat(item: CanvasItem, middle: Vector2, r: float, crown := true) -> void:
	var ink := Ink.new(3.0)
	var fur := UiPalette.WOOD
	for side: float in [-1.0, 1.0]:
		ink.shape([middle + Vector2(side * 0.95, -1.15) * r, middle + Vector2(side * 0.98, -0.2) * r, middle + Vector2(side * 0.25, -0.62) * r], fur)
	ink.disc(middle, Vector2(1.05, 0.86) * r, fur, 10)
	ink.flush(item)
	ink.edge_width = 0.0
	for side: float in [-1.0, 1.0]:
		ink.disc(middle + Vector2(side * 0.42, -0.12) * r, Vector2(0.22, 0.24) * r, UiPalette.GOLD, 8, false)
		ink.box(Rect2(middle + Vector2(side * 0.42 - 0.05, -0.32) * r, Vector2(0.10, 0.40) * r), UiPalette.INK, 0.0, false)
		for i in 2:
			ink.box(Rect2(middle + Vector2(0.55 if side > 0.0 else -1.25, 0.28 + i * 0.20) * r, Vector2(0.70, 0.05) * r), UiPalette.CREAM, 0.0, false)
	ink.disc(middle + Vector2(0.0, 0.34) * r, Vector2(0.44, 0.28) * r, UiPalette.CREAM, 8, false)
	ink.shape([middle + Vector2(-0.12, 0.16) * r, middle + Vector2(0.12, 0.16) * r, middle + Vector2(0.0, 0.32) * r], UiPalette.SHOE, false)
	ink.flush(item)
	if crown:
		ink.edge_width = 3.0
		var top := middle + Vector2(0.0, -0.74) * r
		ink.shape([top + Vector2(-0.46, 0.0) * r, top + Vector2(-0.56, -0.50) * r, top + Vector2(-0.16, -0.16) * r], UiPalette.GOLD)
		ink.shape([top + Vector2(-0.24, 0.0) * r, top + Vector2(0.0, -0.62) * r, top + Vector2(0.24, 0.0) * r], UiPalette.GOLD)
		ink.shape([top + Vector2(0.46, 0.0) * r, top + Vector2(0.56, -0.50) * r, top + Vector2(0.16, -0.16) * r], UiPalette.GOLD)
		ink.box(Rect2(top + Vector2(-0.48, -0.08) * r, Vector2(0.96, 0.20) * r), UiPalette.GOLD)
		ink.flush(item)


static func _goose(item: CanvasItem, middle: Vector2, r: float) -> void:
	var ink := Ink.new(3.0)
	ink.box(Rect2(middle + Vector2(-0.42, -0.1) * r, Vector2(0.70, 1.2) * r), UiPalette.WHITE)
	ink.shape([middle + Vector2(0.45, -0.62) * r, middle + Vector2(1.35, -0.28) * r, middle + Vector2(0.45, -0.02) * r], UiPalette.FLAME[0])
	ink.disc(middle + Vector2(-0.05, -0.38) * r, Vector2(0.70, 0.62) * r, UiPalette.WHITE, 10)
	ink.flush(item)
	ink.disc(middle + Vector2(0.18, -0.50) * r, Vector2(0.12, 0.15) * r, UiPalette.INK, 6, false)
	# Kaşı çatık
	ink.shape([middle + Vector2(-0.12, -0.86) * r, middle + Vector2(0.42, -0.62) * r, middle + Vector2(0.38, -0.54) * r, middle + Vector2(-0.14, -0.74) * r],
		UiPalette.INK, false)
	ink.flush(item)


## Papaz: takkesiyle uykusundan uyandırılmış şato sahibi.
static func _owner(item: CanvasItem, middle: Vector2, r: float) -> void:
	var ink := Ink.new(3.0)
	for side: float in [-1.0, 1.0]:
		ink.disc(middle + Vector2(side * 0.88, 0.05) * r, Vector2(0.22, 0.30) * r, UiPalette.SKIN, 8)
	ink.box(Rect2(middle + Vector2(-0.80, -0.62) * r, Vector2(1.60, 1.42) * r), UiPalette.SKIN, 0.34 * r)
	ink.flush(item)
	ink.shape([middle + Vector2(-0.78, -0.56) * r, middle + Vector2(-0.52, -1.25) * r, middle + Vector2(0.35, -1.45) * r, middle + Vector2(0.78, -0.56) * r],
		UiPalette.NIGHTCAP)
	ink.shape([middle + Vector2(0.30, -1.45) * r, middle + Vector2(0.98, -1.02) * r, middle + Vector2(0.62, -0.80) * r], UiPalette.NIGHTCAP)
	ink.disc(middle + Vector2(1.00, -0.92) * r, Vector2(0.20, 0.20) * r, UiPalette.WHITE, 8)
	ink.box(Rect2(middle + Vector2(-0.90, -0.70) * r, Vector2(1.80, 0.32) * r), UiPalette.WHITE, 0.12 * r)
	ink.flush(item)
	ink.edge_width = 0.0
	for side: float in [-1.0, 1.0]:
		ink.disc(middle + Vector2(side * 0.36, -0.10) * r, Vector2(0.17, 0.19) * r, UiPalette.WHITE, 8, false)
		ink.disc(middle + Vector2(side * 0.36 + 0.04, -0.07) * r, Vector2(0.08, 0.10) * r, UiPalette.INK, 6, false)
		ink.shape([middle + Vector2(0.0, 0.32) * r, middle + Vector2(side * 0.74, 0.26) * r, middle + Vector2(side * 0.62, 0.66) * r, middle + Vector2(0.0, 0.58) * r],
			UiPalette.WHITE, false)
	ink.disc(middle + Vector2(0.0, 0.20) * r, Vector2(0.22, 0.18) * r, UiPalette.SKIN_DARK, 8, false)
	ink.flush(item)


## Boş sandalyeye oturan misafir: çift sandalyede kedi, tekte kaz.
static func draw_guest(item: CanvasItem, chair: int, middle: Vector2, r: float) -> void:
	if chair % 2 == 0:
		_cat(item, middle, r, false)
	else:
		_goose(item, middle, r)


static func guest_name(chair: int) -> StringName:
	return &"CARDS_CAT" if chair % 2 == 0 else &"CARDS_GOOSE"
