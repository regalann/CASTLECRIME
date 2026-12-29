class_name Batak
extends CardGame
## İhaleli batak, dört kişi, herkes kendine oynar. İhaleyi alan kozu seçer ve ilk kâğıdı atar.
## Hamle: ihalede söylenen el sayısı (0 pas), koz seçerken Cards.Suit, oyunda atılan kâğıt.

enum Stage { BID, TRUMP, PLAY }

const PLAYERS := 4
const TRICKS := 13
const LOWEST_BID := 5
## Herkes pas derse ihale ilk konuşana bu sayıyla kalır.
const FORCED_BID := 4
const PASS := 0

var stage := Stage.BID
## Oyuncu -> son söylediği; -1 daha konuşmadı.
var bids: Array[int] = [-1, -1, -1, -1]
var bidder := -1
var trump := -1
## Koz çakıldı; artık kozla da başlanabilir.
var broken := false
## Yerdeki kâğıtlar, atılış sırasıyla; ilkini leader attı.
var trick: Array[int] = []
var leader := 0
## Oyuncu -> aldığı el.
var tricks: Array[int] = [0, 0, 0, 0]
## Son biten el: { cards, leader, winner }.
var last := {}


func _init(rng: RandomNumberGenerator, first := 0) -> void:
	var deck := Cards.shuffled(rng)
	for player in PLAYERS:
		var cards := deck.slice(player * TRICKS, (player + 1) * TRICKS)
		cards.sort()
		hands.append(cards)
	turn = first
	leader = first


func moves() -> Array[int]:
	var out: Array[int] = []
	if is_over():
		return out
	match stage:
		Stage.BID:
			out.append(PASS)
			out.append_array(range(maxi(LOWEST_BID, bids.max() + 1), TRICKS + 1))
		Stage.TRUMP:
			out.assign(Cards.Suit.values())
		Stage.PLAY:
			out = _legal_cards(hand(turn))
	return out


func play(move: int) -> bool:
	if not moves().has(move):
		return false
	match stage:
		Stage.BID:
			_bid(move)
		Stage.TRUMP:
			trump = move
			stage = Stage.PLAY
		Stage.PLAY:
			_throw(move)
	return true


func suggest() -> int:
	var cards := hand(turn)
	match stage:
		Stage.BID:
			var hope := _hope(cards, _best_suit(cards))
			var next := maxi(LOWEST_BID, bids.max() + 1)
			return next if hope >= next else PASS
		Stage.TRUMP:
			return _best_suit(cards)
	var legal := moves()
	var plain := Cards.pick(legal, func(card: int) -> bool: return Cards.suit(card) != trump)
	if trick.is_empty():
		var aces := Cards.pick(plain, func(card: int) -> bool: return Cards.rank(card) == Cards.ACE)
		return aces[0] if not aces.is_empty() else Cards.lowest(legal if plain.is_empty() else plain)
	var best := _winning_card()
	var winning := Cards.pick(legal, func(card: int) -> bool: return _beats(card, best))
	if winning.is_empty():
		return Cards.lowest(legal if plain.is_empty() else plain)
	return Cards.lowest(winning) if trick.size() == PLAYERS - 1 else Cards.highest(winning)


## İhaleyi alan sözünü tutarsa söylediğini kazanır, tutamazsa kaybeder. Ötekiler aldıkları eli kazanır,
## hiç el alamayan batar.
func scores() -> Array[int]:
	var out := tricks.duplicate()
	if is_over():
		var bid := bids[bidder]
		for player in PLAYERS:
			if player == bidder:
				out[player] = bid if tricks[player] >= bid else -bid
			elif tricks[player] == 0:
				out[player] = -bid
	return out


func table() -> Dictionary:
	return { "stage": stage, "bids": bids.duplicate(), "bidder": bidder, "trump": trump, "broken": broken,
			"trick": trick.duplicate(), "leader": leader, "tricks": tricks.duplicate(), "last": last.duplicate(true) }


func _bid(move: int) -> void:
	bids[turn] = move
	if move != PASS:
		bidder = turn
	var talking := range(PLAYERS).filter(func(player: int) -> bool: return bids[player] != PASS and player != bidder)
	if move == TRICKS or talking.is_empty():
		if bidder < 0:
			bidder = leader
			bids[bidder] = FORCED_BID
		stage = Stage.TRUMP
		turn = bidder
		leader = bidder
		return
	turn = (turn + 1) % PLAYERS
	while not talking.has(turn):
		turn = (turn + 1) % PLAYERS


## Renge uyulur ve yerdekini geçebilen geçer; rengi olmayan koz çakar. Koz çakılmışsa renge uymak yeter.
func _legal_cards(cards: Array[int]) -> Array[int]:
	var trumps := Cards.pick(cards, func(card: int) -> bool: return Cards.suit(card) == trump)
	if trick.is_empty():
		var plain := Cards.pick(cards, func(card: int) -> bool: return Cards.suit(card) != trump)
		return cards if broken or plain.is_empty() else plain
	var led := Cards.suit(trick[0])
	var best := _winning_card()
	var same := Cards.pick(cards, func(card: int) -> bool: return Cards.suit(card) == led)
	var must := trumps if same.is_empty() else same
	if must.is_empty():
		return cards
	var higher := Cards.pick(must, func(card: int) -> bool: return _beats(card, best))
	return must if higher.is_empty() else higher


func _throw(card: int) -> void:
	hands[turn].erase(card)
	trick.append(card)
	broken = broken or Cards.suit(card) == trump
	if trick.size() < PLAYERS:
		turn = (turn + 1) % PLAYERS
		return
	var winner := (leader + trick.find(_winning_card())) % PLAYERS
	last = { "cards": trick.duplicate(), "leader": leader, "winner": winner }
	tricks[winner] += 1
	trick.clear()
	leader = winner
	turn = -1 if hands[winner].is_empty() else winner


func _winning_card() -> int:
	return trick.reduce(func(best: int, card: int) -> int: return card if _beats(card, best) else best)


func _beats(card: int, other: int) -> bool:
	if Cards.suit(card) == Cards.suit(other):
		return card > other
	return Cards.suit(card) == trump


func _best_suit(cards: Array[int]) -> int:
	return Cards.Suit.values().reduce(func(a: int, b: int) -> int: return b if _hope(cards, b) > _hope(cards, a) else a)


## Bu koz seçilirse kaç el beklenir: uzun koz, aslar ve yanında kâğıdı olan papazlar.
static func _hope(cards: Array[int], as_trump: int) -> float:
	var out := 0.0
	for suit: int in Cards.Suit.values():
		var ranks := Cards.pick(cards, func(card: int) -> bool: return Cards.suit(card) == suit).map(Cards.rank)
		out += 1.0 if ranks.has(Cards.ACE) else 0.0
		out += 0.6 if ranks.has(Cards.ACE - 1) and ranks.size() > 1 else 0.0
		if suit == as_trump:
			out += maxf(ranks.size() - 3, 0.0)
	return out
