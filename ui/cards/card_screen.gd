class_name CardScreen
extends Control
## Üsteki kâğıt masasına oturanın ekranı: eli, ortadaki kâğıtlar, sıra ve puanlar. Oyunu CardTable oynatır;
## burası onun view'unu çizer ve seçimi ask() ile yollar. Yapılabilecek hamleler view.moves'ta gelir.
## Fare serbesttir: üstüne gelince seçer, sol tık oynar. Tekerlek ve koldaki yön tuşları da seçer.

const BADGE := 62.0            # masadakilerin yüzü
const _HOLD := 1.0             # sn, alınan kâğıtlar ortada bu kadar bekler
const _FLY := 0.35             # sn
const _OPTION := 64.0          # seçenek harfi
const _OPTION_GAP := 46.0
const _BADGE_X := 230.0        # yanımdakilerin ekranın kenarına uzaklığı
const _HAND_ORDER: Array[int] = [0, 1, 3, 2]   # renkler elde bir kırmızı bir siyah dizilsin
const _PILE_SHOWN := 5

## Masaya oturunca ve kalkınca.
signal seated_changed

## Bir kâğıdın ekrandaki yeri; her karede hedefine kayar.
class Spot:
	var at := Vector2.ZERO
	var angle := 0.0
	var size := 1.0

## Alınan kâğıt: biraz bekler, sonra alana uçar.
class Leaving:
	var card := 0
	var to := 0       # oyundaki sıra
	var age := 0.0

var book: CrewBook
var table: CardTable:
	set(value):
		if table == value:
			return
		if is_instance_valid(table) and table.changed.is_connected(_on_changed):
			table.changed.disconnect(_on_changed)
		table = value
		_forget()
		if table:
			table.changed.connect(_on_changed)
		_on_changed()

var wheel_open := false     # emote çarkı ortadayken yalnızca el ve yüzler görünür, tıklama çarkındır

var _seated := false
var _spots: Dictionary[int, Spot] = {}
var _leaving: Array[Leaving] = []
var _last := {}
var _pick := -1            # choices() içindeki sırası
var _turn_for := 0.0       # sıradaki kaç saniyedir düşünüyor
var _turn := -1
var _time := 0.0
var _call := Springs.new(12, 0.0)   # "PİŞTİ!"
var _call_left := 0.0
var _note := &""           # kim ne yaptı
var _note_name := ""
var _small := StretchStyle.small()
var _big := StretchStyle.big()
var _gold := StretchStyle.big(UiPalette.GOLD)


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_call.damping = 9.0
	_gold.striped = true


func setup(crew: CrewBook) -> void:
	book = crew


## Bu oyuncu masada mı?
func is_seated() -> bool:
	return my_chair() >= 0


func my_chair() -> int:
	return _view().get("seats", []).find(book.local_id) if book else -1


## Oynanan oyun sürüyor mu? Biten oyunun masası, yenisi başlayana kadar durur.
func is_playing() -> bool:
	return _view().get("game", &"") != &"" and _view().turn >= 0


func my_turn() -> bool:
	return is_playing() and _view().me >= 0 and _view().me == _view().turn


func _view() -> Dictionary:
	return table.view if is_instance_valid(table) else {}


func _is_batak() -> bool:
	return _view().get("game", &"") == &"batak"


func _stage() -> int:
	return _view().table.stage if _is_batak() else Batak.Stage.PLAY


## Seçilebilecekler: oyun adları, ihale, koz ya da atılabilecek kâğıtlar.
func choices() -> Array:
	if not is_seated():
		return []
	if not is_playing():
		return CardTable.GAMES.keys()
	if not my_turn():
		return []
	var moves: Array = _view().moves
	if _stage() != Batak.Stage.PLAY:
		return moves
	return _hand().filter(func(card: int) -> bool: return moves.has(card))


## Seçeneği oynar; seçili bir şey yoksa bir şey yapmaz.
func play_picked() -> void:
	var all := choices()
	if _pick < 0 or _pick >= all.size():
		return
	var choice: Variant = all[_pick]
	_pick = -1
	if is_playing():
		table.ask(&"play", choice)
	else:
		table.ask(choice)


func _hand() -> Array:
	var cards: Array = _view().get("hand", []).duplicate()
	cards.sort_custom(func(a: int, b: int) -> bool:
		var first := _HAND_ORDER.find(Cards.suit(a))
		var second := _HAND_ORDER.find(Cards.suit(b))
		return a < b if first == second else first < second)
	return cards


func _forget() -> void:
	_spots.clear()
	_leaving.clear()
	_last = {}
	_pick = -1
	_turn = -1
	_call_left = 0.0
	_note = &""


func _on_changed() -> void:
	if is_seated() != _seated:
		_seated = is_seated()
		seated_changed.emit()
	if not is_seated():
		_forget()
		return
	var view := _view()
	if view.game != &"":
		var last: Dictionary = view.table.last
		# Yeni el dağıtılınca önceki oyunun kâğıtları kalkar.
		if last.is_empty() and not _last.is_empty():
			_forget()
		if not last.is_empty() and last != _last:
			_take(last)
		_last = last
	if view.get("turn", -1) != _turn or my_turn():
		_turn_for = 0.0
	_turn = view.get("turn", -1)
	if _pick >= choices().size():
		_pick = -1
	queue_redraw()


## Ortadan alınan kâğıtlar hemen kaybolmaz: ne atıldığı görülsün.
func _take(last: Dictionary) -> void:
	var cards: Array = []
	var taker := 0
	if _is_batak():
		cards = last.cards
		taker = last.winner
	elif last.won == &"":
		return
	else:
		for card: int in _spots:
			if not _view().hand.has(card) and not _leaving.any(func(l: Leaving) -> bool: return l.card == card):
				cards.append(card)
		if not cards.has(last.card):
			cards.append(last.card)
		taker = last.player
		if last.won == &"pisti":
			_call_left = 2.0
			_call.reset(12, 0.0)
	for card: int in cards:
		var going := Leaving.new()
		going.card = card
		going.to = taker
		_leaving.append(going)
		if not _spots.has(card):
			var thrower: int = last.player if last.has("player") else (last.leader + cards.find(card)) % cards.size()
			_spots[card] = _spot_at(badge_at(thrower), 0.4)
	_note = &"CARDS_TOOK"
	_note_name = name_of(taker)


static func _spot_at(at: Vector2, scale_by := 1.0) -> Spot:
	var spot := Spot.new()
	spot.at = at
	spot.size = scale_by
	return spot


## Oyundaki sıradan oyuncunun adı.
func name_of(player: int) -> String:
	var chair: int = _view().chairs[player]
	var id: int = _view().seats[chair]
	if id == CardTable.GUEST:
		return tr(CardArt.guest_name(chair))
	var member := book.by_id(id)
	return member.name if member else "?"


## Masadaki yer: 0 ben, 1 sağım, 2 karşım, 3 solum. Sandalyeler yukarıdan bakınca saat yönünün tersine sayılır.
func _side(player: int) -> int:
	return posmod(_view().chairs[player] - my_chair(), CardTable.CHAIRS)


func center() -> Vector2:
	return Vector2(size.x * 0.5, minf(size.y * 0.61, size.y - 415.0))   # altında sıra yazısı ve elim durur


func badge_at(player: int) -> Vector2:
	match _side(player):
		1:
			return Vector2(size.x - _BADGE_X, size.y * 0.42)
		2:
			return Vector2(size.x * 0.5, 96.0)
		3:
			return Vector2(_BADGE_X, size.y * 0.42)
	return Vector2(150.0, size.y - 190.0)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_seated():
		return
	_time += delta
	_turn_for += delta
	_call_left -= delta
	for i in _call.goal.size():
		_call.goal[i] = 130.0 if _call_left > 0.0 else 0.0
	_call.step(delta)
	for going: Leaving in _leaving:
		going.age += delta
	_leaving = _leaving.filter(func(going: Leaving) -> bool: return going.age < _HOLD + _FLY)
	_move_cards(delta)
	queue_redraw()


## Her kâğıdın hedefi: elim, orta ya da alanın önü.
func _move_cards(delta: float) -> void:
	var wanted: Dictionary[int, Spot] = {}
	var view := _view()
	if view.game != &"":
		var hand := _hand()
		var picked: Variant = choices()[_pick] if _pick >= 0 and _pick < choices().size() else null
		for i in hand.size():
			var spot := _spot_at(_hand_at(i, hand.size()))
			if _choosing_card():
				spot.at.y += -46.0 if picked == hand[i] else 0.0 if view.moves.has(hand[i]) else 34.0
			wanted[hand[i]] = spot
		var middle := _middle_cards()
		for i in middle.size():
			wanted[middle[i]] = _middle_at(i, middle)
	for going: Leaving in _leaving:
		if going.age >= _HOLD:
			wanted[going.card] = _spot_at(badge_at(going.to), 0.25)
		elif not wanted.has(going.card):
			var stay := _spot_at(_spots[going.card].at if _spots.has(going.card) else center())
			if _is_batak():
				stay = _trick_spot((view.table.last.leader + view.table.last.cards.find(going.card)) % CardTable.CHAIRS, going.card)
			elif going.card == _last.get("card", -1):
				stay = _spot_at(center() + Vector2(34.0, -10.0))
			stay.angle = _tilt(going.card)
			wanted[going.card] = stay
	var pull := 1.0 - exp(-13.0 * delta)
	for card in wanted:
		if not _spots.has(card):
			_spots[card] = _spot_at(_origin(card), 0.4)
		var spot := _spots[card]
		spot.at = spot.at.lerp(wanted[card].at, pull)
		spot.angle = lerpf(spot.angle, wanted[card].angle, pull)
		spot.size = lerpf(spot.size, wanted[card].size, pull)
	for card: int in _spots.keys():
		if not wanted.has(card):
			_spots.erase(card)


## Ekrana ilk kez gelen kâğıt: atan oyuncudan ya da ortadaki desteden.
func _origin(card: int) -> Vector2:
	var view := _view()
	if _is_batak() and view.table.trick.has(card):
		return badge_at((view.table.leader + view.table.trick.find(card)) % CardTable.CHAIRS)
	if not _is_batak() and view.table.last.get("card", -1) == card:
		return badge_at(view.table.last.player)
	return center()


func _middle_cards() -> Array:
	var on_table: Dictionary = _view().table
	return on_table.trick if _is_batak() else on_table.pile.slice(-_PILE_SHOWN)


func _middle_at(index: int, cards: Array) -> Spot:
	if _is_batak():
		return _trick_spot((_view().table.leader + index) % CardTable.CHAIRS, cards[index])
	var spot := _spot_at(center() + Vector2((index - cards.size() + 1) * 34.0 + 10.0, 0.0))
	spot.angle = _tilt(cards[index])
	return spot


func _trick_spot(player: int, card: int) -> Spot:
	var way: Vector2 = [Vector2(0, 62), Vector2(122, 0), Vector2(0, -62), Vector2(-122, 0)][_side(player)]
	var spot := _spot_at(center() + way)
	spot.angle = _tilt(card) * 0.6
	return spot


## Elle atılmış gibi hafif yamuk; her kâğıdın yamukluğu hep aynıdır.
static func _tilt(card: int) -> float:
	return deg_to_rad(float(card * 37 % 17) - 8.0)


func _hand_step(count: int) -> float:
	return minf(CardArt.SIZE.x + 8.0, (size.x - 620.0) / maxf(count - 1.0, 1.0))


func _hand_at(index: int, count: int) -> Vector2:
	return Vector2(size.x * 0.5 + (index - (count - 1) * 0.5) * _hand_step(count), size.y - 92.0)


func _choosing_card() -> bool:
	return my_turn() and _stage() == Batak.Stage.PLAY


## choices() ile aynı sırada tıklanacak yerler.
func rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var all := choices()
	if _choosing_card():
		var hand := _hand()
		var step := _hand_step(hand.size())
		for card: int in all:
			var i := hand.find(card)
			var at := _hand_at(i, hand.size()) - CardArt.SIZE * 0.5
			out.append(Rect2(at - Vector2(0, 46), Vector2(CardArt.SIZE.x if i == hand.size() - 1 else minf(step, CardArt.SIZE.x), CardArt.SIZE.y + 80.0)))
		return out
	var shrink := _option_letter() / _OPTION
	var gap := _OPTION_GAP * shrink
	var x := center().x - _options_width() * shrink * 0.5
	for choice: Variant in all:
		var wide := _option_width(choice) * shrink + gap
		out.append(Rect2(x, _options_y() - 110.0, wide, 140.0))
		x += wide
	return out


## Seçenekler sağımdaki ile solumdakinin arasına sığmıyorsa hepsi birlikte küçülür.
func _option_letter() -> float:
	return _OPTION * minf((size.x - 2.0 * (_BADGE_X + BADGE + 16.0)) / _options_width(), 1.0)


func _options_width() -> float:
	return choices().reduce(func(sum: float, choice: Variant) -> float: return sum + _option_width(choice) + _OPTION_GAP, 0.0)


func _options_y() -> float:
	return center().y + 60.0


func _option_width(choice: Variant) -> float:
	return 74.0 if _picks_suit() else StretchType.width(_option_text(choice), _OPTION, _big)


func _picks_suit() -> bool:
	return my_turn() and _stage() == Batak.Stage.TRUMP


func _option_text(choice: Variant) -> String:
	if choice is StringName:
		return StretchType.upper(tr(StringName("CARDS_" + String(choice).to_upper())))
	return StretchType.upper(tr(&"CARDS_PASS")) if choice == Batak.PASS else str(choice)


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not is_seated() or wheel_open:
		return
	if event is InputEventMouseMotion:
		_point_at((make_input_local(event) as InputEventMouseMotion).position)
	elif event.is_action_pressed(Controls.SLOT_NEXT):
		_step(1)
	elif event.is_action_pressed(Controls.SLOT_PREVIOUS):
		_step(-1)
	elif event.is_action_pressed(Controls.USE_ITEM):
		if event is InputEventMouseButton:
			_point_at((make_input_local(event) as InputEventMouseButton).position)
		play_picked()


func _point_at(at: Vector2) -> void:
	_pick = -1
	var all := rects()
	for i in all.size():
		if all[i].has_point(at):
			_pick = i


func _step(by: int) -> void:
	var count := choices().size()
	if count > 0:
		_pick = posmod(_pick + by, count) if _pick >= 0 else 0 if by > 0 else count - 1


func _draw() -> void:
	if not is_seated():
		return
	KeyHint.draw(self, Controls.INTERACT, tr(&"CARDS_LEAVE"), Vector2(size.x - 40.0 - KeyHint.width(Controls.INTERACT, tr(&"CARDS_LEAVE")) * 0.5, size.y - 220.0), [100.0])
	var dealt: bool = _view().game != &""
	if not wheel_open:
		if dealt:
			_draw_middle()
		_draw_status()
		_draw_options()
	if dealt:
		for player in _view().chairs.size():
			_draw_badge(player)
		var hand := _hand()
		for card: int in hand:
			var out: bool = _choosing_card() and not _view().moves.has(card)
			_draw_card(card, 1.0 if out else 0.0)
	if _call.value[0] > 1.0 and not wheel_open:
		StretchType.draw_centered(self, StretchType.upper(tr(&"CARDS_PISTI_CALL")), center() + Vector2(0, -130), 120.0, _gold, _call.value)


func _draw_card(card: int, dark := 0.0) -> void:
	if not _spots.has(card):
		return
	var spot := _spots[card]
	CardArt.draw(self, card, Transform2D(spot.angle, Vector2.ONE * spot.size, 0.0, spot.at), dark)


func _draw_middle() -> void:
	var on_table: Dictionary = _view().table
	if not _is_batak() and on_table.hidden > 0:
		for i in on_table.hidden:
			CardArt.draw_back(self, Transform2D(deg_to_rad(-14.0 + i * 9.0), center() + Vector2(-142.0 - _middle_cards().size() * 34.0 - i * 8.0, 0.0)))
	for going: Leaving in _leaving:
		_draw_card(going.card)
	for card: int in _middle_cards():
		_draw_card(card)
	if not _is_batak() and on_table.pile.size() + on_table.hidden > 1:
		_write(tr(&"CARDS_PILE") % (on_table.pile.size() + on_table.hidden), center() + Vector2(0, 124), 26.0, UiPalette.CREAM)


## Yüzü, adı, puanı ve elindeki kâğıtlar. Sırası gelen büyür; yanındaki mum erirken düşünür.
func _draw_badge(player: int) -> void:
	var view := _view()
	var at := badge_at(player)
	var chair: int = view.chairs[player]
	var id: int = view.seats[chair]
	var active: bool = view.turn == player
	var grow := 1.18 if active else 1.0
	# Solumda oturanın kâğıtları dışarıda kalır: ihale sayıları ortaya sığsın.
	var outward := -1.0 if _side(player) == 3 else 1.0
	var ink := Ink.new(4.0)
	if id == CardTable.GUEST:
		CardArt.draw_guest(self, chair, at, BADGE * 0.62 * grow)
	else:
		var member := book.by_id(id)
		ThiefFigure.head(ink, at + Vector2(0, 40.0 * grow), 190.0 * grow, member.hat if member else 0)
	if active:
		var left := clampf(1.0 - _turn_for / CardTable.PLAYER_THINKS, 0.0, 1.0)
		Candle.draw(ink, at + Vector2(-92.0 * outward, 46.0), 14.0 + 62.0 * left, 18.0, _time)
	ink.flush(self)
	var mine := _side(player) == 0
	if not mine:
		var count: int = view.counts[player]
		for i in count:
			var turn := (i - (count - 1) * 0.5) * 0.09
			CardArt.draw_back(self, Transform2D(turn, Vector2.ONE * 0.30, 0.0, at + Vector2((86.0 + count * 3.5) * outward + (i - count * 0.5) * 7.0, 14.0 + absf(turn) * 14.0)))
	var winner: bool = view.winners.has(player)
	_write(name_of(player), at + Vector2(0, 82), 28.0, UiPalette.GOLD if active or winner else UiPalette.CREAM)
	_write(_score_text(player), at + Vector2(0, 118), 30.0, UiPalette.GOLD if winner else UiPalette.CREAM)
	if _is_batak() and view.table.bidder == player and view.table.trump >= 0:
		var mark := at + Vector2(StretchType.width(_score_text(player), 30.0, _small) * 0.5 + 28.0, 107.0)
		_draw_suit(view.table.trump, mark, Vector2(13, 16))


## Piştide puan; batakta aldığı el, ihaleyi alanda "3/7".
func _score_text(player: int) -> String:
	var view := _view()
	if not _is_batak() or view.turn < 0:
		return str(view.scores[player])
	if view.table.stage == Batak.Stage.BID:
		var bid: int = view.table.bids[player]
		return "…" if bid < 0 else StretchType.upper(tr(&"CARDS_PASS")) if bid == Batak.PASS else str(bid)
	if view.table.bidder == player:
		return "%d/%d" % [view.table.tricks[player], view.table.bids[player]]
	return str(view.table.tricks[player])


## Kâğıdın üstünde okunduğu gibi okunsun diye işaretin altında açık renk bir pul durur.
func _draw_suit(suit: int, at: Vector2, half: Vector2) -> void:
	var ink := Ink.new(3.0)
	ink.disc(at, Vector2.ONE * half.y * 1.7, UiPalette.CREAM, 12)
	ink.flush(self)
	ink.edge_width = 0.0
	CardArt.pip(ink, suit, at, half, CardArt.ink_of(suit))
	ink.flush(self)


func _draw_status() -> void:
	var line := ""
	var color := UiPalette.CREAM
	if not is_playing():
		line = tr(&"CARDS_PLAY")
		if _view().game != &"":
			line = tr(&"CARDS_WON") % ", ".join(_view().winners.map(name_of))
			color = UiPalette.GOLD
		_write(tr(&"CARDS_GUESTS"), Vector2(center().x, _options_y() + 60.0), 26.0, UiPalette.CREAM)
	elif my_turn():
		color = UiPalette.GOLD
		line = tr([&"CARDS_BID", &"CARDS_TRUMP", &"CARDS_YOUR_TURN"][_stage()])
	elif not _leaving.is_empty() and _note != &"":
		line = tr(_note) % _note_name
	else:
		line = tr(&"CARDS_TURN") % name_of(_view().turn)
	var y := _options_y() - 130.0 if not is_playing() or _stage() != Batak.Stage.PLAY and my_turn() else size.y - 226.0
	_write(line, Vector2(center().x, y), 34.0, color)


## Oyun adı, ihale ya da koz. Sayılar kendileri kadar uzundur.
func _draw_options() -> void:
	if _choosing_card():
		return
	var all := choices()
	var places := rects()
	var letter := _option_letter() if not all.is_empty() else _OPTION
	for i in all.size():
		var chosen := i == _pick
		var middle := places[i].get_center().x
		if _picks_suit():
			_draw_suit(all[i], Vector2(middle, _options_y() - 26.0), Vector2(27, 33) * (1.3 if chosen else 1.0))
			continue
		_big.fill = UiPalette.GOLD if chosen else UiPalette.CREAM
		var tall := 100.0
		if all[i] is int and all[i] != Batak.PASS:
			tall = 72.0 + 5.0 * int(all[i])
		StretchType.draw_centered(self, _option_text(all[i]), Vector2(middle, _options_y()), letter, _big, [tall * (1.22 if chosen else 1.0)])


func _write(text: String, at: Vector2, letter: float, color: Color) -> void:
	_small.fill = color
	StretchType.draw_centered(self, StretchType.upper(text), at, letter, _small)
