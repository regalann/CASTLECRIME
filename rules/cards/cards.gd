class_name Cards
extends RefCounted
## Elli iki kâğıtlık deste. Kâğıt 0-51 arası bir sayıdır; ağdan da böyle geçer.

enum Suit { SPADES, HEARTS, DIAMONDS, CLUBS }

const COUNT := 52
const JACK := 11
const ACE := 14


## rank: 2-10, sonra vale 11, kız 12, papaz 13, as 14.
static func of(card_suit: Suit, card_rank: int) -> int:
	return card_suit * 13 + card_rank - 2


static func suit(card: int) -> Suit:
	return (card / 13) as Suit


static func rank(card: int) -> int:
	return card % 13 + 2


static func shuffled(rng: RandomNumberGenerator) -> Array[int]:
	var deck: Array[int] = []
	deck.assign(range(COUNT))
	for i in range(COUNT - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var card := deck[i]
		deck[i] = deck[j]
		deck[j] = card
	return deck


## Koşulu sağlayan kâğıtlar.
static func pick(from: Array[int], condition: Callable) -> Array[int]:
	var out: Array[int] = []
	out.assign(from.filter(condition))
	return out


static func highest(from: Array[int]) -> int:
	return from.reduce(func(a: int, b: int) -> int: return b if rank(b) > rank(a) else a)


static func lowest(from: Array[int]) -> int:
	return from.reduce(func(a: int, b: int) -> int: return b if rank(b) < rank(a) else a)
