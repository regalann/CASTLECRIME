class_name Pisti
extends CardGame
## Pişti, 2-4 kişi, herkes kendine oynar. Üstteki kâğıdın aynısını ya da vale atan ortayı alır.
## Hamle: atılan kâğıt.

const HAND := 4
const PISTI := 10
const JACK_PISTI := 20
const MOST_CARDS := 3
## Ortada bu kadar kâğıt birikmeden misafir valesini harcamaz.
const WORTH_A_JACK := 4

## Ortadaki kâğıtlar, sonuncusu üstte.
var pile: Array[int] = []
## Ortanın altındaki açılmamış kâğıtlar; ortayı ilk alana gider.
var hidden: Array[int] = []
## Son hamle: { player, card, won }. won: "" attı, "take" ortayı aldı, "pisti" pişti yaptı.
var last := {}

var _stock: Array[int] = []
var _points: Array[int] = []
var _taken: Array[int] = []
var _last_taker := -1


func _init(players: int, rng: RandomNumberGenerator, first := 0) -> void:
	_stock = Cards.shuffled(rng)
	turn = first
	_points.resize(players)
	_taken.resize(players)
	for i in HAND - 1:
		hidden.append(_stock.pop_back())
	# Vale açılırsa ilk oynayan kazançlı çıkar; destede vale olmayan ilk kâğıt açılır.
	var open := _stock.rfind_custom(func(card: int) -> bool: return Cards.rank(card) != Cards.JACK)
	pile.append(_stock.pop_at(open))
	_deal()


func moves() -> Array[int]:
	return [] if is_over() else hand(turn)


func play(move: int) -> bool:
	if is_over() or not hands[turn].has(move):
		return false
	hands[turn].erase(move)
	last = { "player": turn, "card": move, "won": _drop(move) }
	turn = (turn + 1) % hands.size()
	if hands[turn].is_empty():
		if _stock.size() < hands.size() * HAND:
			_finish()
		else:
			_deal()
	return true


func suggest() -> int:
	var cards := hand(turn)
	if not pile.is_empty():
		var top := Cards.rank(pile[-1])
		var same := Cards.pick(cards, func(card: int) -> bool: return Cards.rank(card) == top)
		if not same.is_empty():
			return same[0]
		var jacks := Cards.pick(cards, func(card: int) -> bool: return Cards.rank(card) == Cards.JACK)
		if not jacks.is_empty() and (pile.size() >= WORTH_A_JACK or jacks.size() == cards.size()):
			return jacks[0]
	var plain := Cards.pick(cards, func(card: int) -> bool: return Cards.rank(card) != Cards.JACK)
	return cards[0] if plain.is_empty() else plain.reduce(func(a: int, b: int) -> int: return b if worth(b) < worth(a) else a)


func scores() -> Array[int]:
	var out := _points.duplicate()
	var most: int = _taken.max()
	if is_over() and _taken.count(most) == 1:
		out[_taken.find(most)] += MOST_CARDS
	return out


func table() -> Dictionary:
	return { "pile": pile.duplicate(), "hidden": hidden.size(), "taken": _taken.duplicate(), "stock": _stock.size(),
			"last": last.duplicate() }


## Alınan kâğıdın puanı.
static func worth(card: int) -> int:
	if card == Cards.of(Cards.Suit.DIAMONDS, 10):
		return 3
	if card == Cards.of(Cards.Suit.CLUBS, 2):
		return 2
	return 1 if Cards.rank(card) in [Cards.JACK, Cards.ACE] else 0


func _drop(card: int) -> StringName:
	var jack := Cards.rank(card) == Cards.JACK
	var same := not pile.is_empty() and Cards.rank(pile[-1]) == Cards.rank(card)
	var takes := same or (jack and not pile.is_empty())
	# Altında kapalı kâğıt duran tek kâğıt pişti sayılmaz.
	var is_pisti := same and pile.size() == 1 and hidden.is_empty()
	pile.append(card)
	if not takes:
		return &""
	if is_pisti:
		_points[turn] += JACK_PISTI if jack else PISTI
	_collect(turn)
	return &"pisti" if is_pisti else &"take"


func _collect(player: int) -> void:
	for card in pile + hidden:
		_points[player] += worth(card)
	_taken[player] += pile.size() + hidden.size()
	_last_taker = player
	pile.clear()
	hidden.clear()


func _deal() -> void:
	hands.clear()
	for player in _points.size():
		var cards: Array[int] = []
		for i in HAND:
			cards.append(_stock.pop_back())
		cards.sort()
		hands.append(cards)


## Ortada kalanı son alan alır.
func _finish() -> void:
	if _last_taker >= 0:
		_collect(_last_taker)
	turn = -1
