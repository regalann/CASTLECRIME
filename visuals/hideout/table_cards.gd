class_name TableCards
extends Node3D
## Kâğıt masasının üstü: ortadaki kâğıtlar, kalan deste ve herkesin önünde biriken kazandıkları. Oturanlar ve ellerindeki
## yelpaze `interact/card_seats.gd`dedir. Yalnızca `CardTable.view`e bakar; oturmayan arkadaşlar da oyunu buradan izler.
## Alınan kâğıtların bekleme ve uçma süresi oturanın ekranındakiyle (`ui/cards/card_screen.gd`) aynıdır.

const HOLD := 1.0          # sn, alınan kâğıtlar ortada bu kadar bekler
const FLY := 0.35          # sn
const ARC := 0.14          # m, uçan kâğıdın yükselişi
const LAYER := 0.0016      # m, üst üste iki kâğıdın arası
const SHOWN := 6           # piştide ortada görünen kâğıt
const TRICK := 0.17        # m, batakta atılan kâğıdın ortaya uzaklığı
const SIZE := 1.4          # kâğıtlar masanın çevresinden de okunsun
const HAND_UP := 0.24      # m, oturanın eli masanın bu kadar üstündedir
const WON_AT := Vector3(0.27, 0.0, -0.04)   # kazandıkları, oturanın sağında
const DEAL := 4            # dağıtırken uçtuğu görülen kâğıt, kişi başı
const DEAL_GAP := 0.05     # sn, dağıtılan iki kâğıdın arası
const GOLD := Color("ffe27a")

const CARD := preload("res://assets/hideout/card.glb")
const DECK := preload("res://assets/hideout/card_deck.glb")

## Masada duran ya da uçan kâğıt.
class Paper:
	var node: Node3D
	var from: Transform3D
	var to: Transform3D
	var age := 0.0       # sn; eksiyse uçmayı bekler
	var wait := INF      # sn, ortadan kalkmasına
	var home: Transform3D

var table: CardTable

var _spots: Dictionary[StringName, Transform3D] = {}
var _papers: Dictionary[int, Paper] = {}   # ortadaki kâğıtlar
var _leaving: Array[Paper] = []            # alınan ve dağıtılanlar
var _stock := DECK.instantiate() as Node3D
var _under := DECK.instantiate() as Node3D # piştide ortanın altındaki kapalılar
var _won: Array[Node3D] = []
var _last := {}
var _counts: Array = []
var _over := true

func setup(_layout: LevelLayout, _theme: CastleTheme) -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION]):
		if marker.tag == &"cards" and marker.model:
			_lay(marker.model)
	var tables := get_tree().root.find_children("*", "CardTable", true, false)
	if tables.is_empty() or _spots.is_empty():
		return
	table = tables[0]
	table.changed.connect(_show.bind(false))
	_show(true)

func _lay(model: Node3D) -> void:
	for spot: StringName in [&"pile", &"deck", &"hand_1", &"hand_2", &"hand_3", &"hand_4"]:
		var node := model.find_child(spot, true, false) as Node3D
		if node == null:
			_spots.clear()
			return
		_spots[spot] = (global_transform.affine_inverse() * node.global_transform).orthonormalized()
	_add(_stock, _spots[&"deck"])
	_add(_under, _spots[&"pile"] * Transform3D(Basis(Vector3.UP, 0.4), Vector3.ZERO))
	for chair in CardTable.CHAIRS:
		_won.append(_add(DECK.instantiate() as Node3D, _hand(chair) * Transform3D(Basis.IDENTITY, WON_AT)))

func _add(thing: Node3D, at: Transform3D) -> Node3D:
	add_child(thing)
	thing.transform = at
	thing.hide()
	for part: GeometryInstance3D in [thing] if thing is GeometryInstance3D else thing.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.scale = Vector3(SIZE, part.scale.y, SIZE) if thing != part else part.scale
	return thing

func _hand(chair: int) -> Transform3D:
	return _spots[StringName("hand_%d" % (chair + 1))]

## `sudden`: masa yeni kuruldu; olmuş bitmiş uçuşlar gösterilmez.
func _show(sudden: bool) -> void:
	var view := table.view
	if view.get("game", &"") == &"":
		_forget()
		return
	var last: Dictionary = view.table.last
	# Yeni el dağıtıldı.
	if last.is_empty() and not _last.is_empty() or _counts and view.counts.size() != _counts.size():
		_forget()
	if last != _last and not last.is_empty() and not sudden:
		_take(view, last)
	_last = last
	_place(view, sudden)
	_deal(view, sudden)
	if _leaving.is_empty():
		_tally()
	if view.turn < 0 and not _over and not sudden:
		_cheer(view)
	_over = view.turn < 0

func _forget() -> void:
	for paper: Paper in _papers.values() + _leaving:
		paper.node.queue_free()
	_papers.clear()
	_leaving.clear()
	_last = {}
	_counts = []
	_over = true
	for thing: Node3D in _won + [_stock, _under]:
		thing.hide()

## Ortayı biri aldı: son atılan kâğıt da görülsün diye hepsi biraz bekler, sonra alanın önüne uçar.
func _take(view: Dictionary, last: Dictionary) -> void:
	var batak: bool = view.game == &"batak"
	if not batak and last.won == &"":
		return
	var cards: Array = last.cards if batak else [last.card]
	for i in cards.size():
		if not _papers.has(cards[i]):
			var chair: int = view.chairs[(last.leader + i) % cards.size() if batak else last.player]
			_throw(cards[i], chair, _trick_at(chair, cards[i]) if batak else _pile_at(_papers.size(), cards[i]))
	var taker: int = view.chairs[last.winner if batak else last.player]
	var home := _hand(taker) * Transform3D(Basis(Vector3.BACK, PI), WON_AT + Vector3.UP * 0.02)
	for paper: Paper in _papers.values():
		_leave(paper, home, HOLD)
	_papers.clear()
	if not batak and last.won == &"pisti":
		# Ortadaki kâğıtların üstünü kapatmasın; kimin yaptığı da belli olur.
		Particles.burst(self, to_global(_hand(taker).origin + Vector3.UP * HAND_UP), 14, 0.9, Particles.star_mesh(0.05), GOLD, 1.8, 3.0)

## Ortada olması gerekenler. Yeni kâğıt atılınca bekleyenler hemen gider, üst üste binmezler.
func _place(view: Dictionary, sudden: bool) -> void:
	var batak: bool = view.game == &"batak"
	var cards: Array = view.table.trick if batak else view.table.pile
	var first := 0 if batak else maxi(cards.size() - SHOWN, 0)
	for card: int in _papers.keys():
		if cards.find(card) < first:
			_papers[card].node.queue_free()
			_papers.erase(card)
	for i in range(first, cards.size()):
		var card: int = cards[i]
		if _papers.has(card):
			continue
		for old in _leaving:
			old.wait = minf(old.wait, 0.0)
		var by := -1
		if batak:
			by = view.chairs[(view.table.leader + i) % CardTable.CHAIRS]
		elif view.table.last.get("card", -1) == card:
			by = view.chairs[view.table.last.player]
		var paper := _throw(card, by, _trick_at(by, card) if batak else _pile_at(i, card))
		if sudden:
			paper.age = FLY
	_stack(_under, 0 if batak else view.table.hidden)
	_stack(_stock, 0 if batak else view.table.stock)

## Eline kâğıt gelen herkese desteden birkaç kapalı kâğıt uçar.
func _deal(view: Dictionary, sudden: bool) -> void:
	var from := _spots[&"pile" if view.game == &"batak" else &"deck"] * Transform3D(Basis(Vector3.BACK, PI), Vector3.UP * 0.03)
	for player: int in view.counts.size():
		var had: int = _counts[player] if _counts else 0
		if sudden or view.counts[player] <= had:
			continue
		var to := _held(_hand(view.chairs[player]))
		for i in DEAL:
			var paper := _paper(from, to)
			paper.age = -DEAL_GAP * (i * view.counts.size() + player)
			paper.node.hide()
			_leave(paper, to, FLY - paper.age)
	_counts = view.counts.duplicate()

## `chair` eksiyse kâğıt desteden açılır.
func _throw(card: int, chair: int, to: Transform3D) -> Paper:
	var paper := _paper(_held(_hand(chair)) if chair >= 0 else _spots[&"deck"], to)
	CardFace.apply(paper.node, Cards.rank(card), Cards.suit(card))
	_papers[card] = paper
	return paper

func _paper(from: Transform3D, to: Transform3D) -> Paper:
	var paper := Paper.new()
	paper.node = _add(CARD.instantiate() as Node3D, from)
	paper.node.show()
	paper.from = from
	paper.to = to
	return paper

func _leave(paper: Paper, home: Transform3D, wait: float) -> void:
	paper.home = home
	paper.wait = wait
	_leaving.append(paper)

## Elde tutulan kâğıt: masanın üstünde, yüzü tutana dönük.
func _held(hand: Transform3D) -> Transform3D:
	return hand * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(70.0)), Vector3(0.0, HAND_UP, 0.1))

## Elle atılmış gibi yamuk; bir kâğıdın yamukluğu hep aynıdır.
static func _tilt(card: int) -> float:
	return deg_to_rad(float(card * 37 % 41) - 20.0)

func _pile_at(index: int, card: int) -> Transform3D:
	var off := Vector3(float(card * 13 % 7) - 3.0, 0.0, float(card * 5 % 7) - 3.0) * 0.005
	return _spots[&"pile"] * Transform3D(Basis(Vector3.UP, _tilt(card)), off + Vector3.UP * LAYER * (index + 4))

func _trick_at(chair: int, card: int) -> Transform3D:
	var pile := _spots[&"pile"]
	var hand := _hand(chair)
	var way := (hand.origin - pile.origin).normalized()
	return Transform3D(hand.basis * Basis(Vector3.UP, _tilt(card) * 0.5), pile.origin + way * TRICK + Vector3.UP * LAYER * (1 + chair))

## `count` kâğıtlık deste; kâğıt yoksa görünmez.
func _stack(deck: Node3D, count: int) -> void:
	deck.visible = count > 0
	deck.scale = Vector3(1.0, maxf(count, 1) / float(Cards.COUNT), 1.0)

## Kimin önünde ne kadar biriktiği: piştide aldığı kâğıtlar, batakta aldığı eller.
func _tally() -> void:
	var view := table.view
	if view.get("game", &"") == &"":
		return
	var batak: bool = view.game == &"batak"
	for chair in CardTable.CHAIRS:
		var player: int = view.chairs.find(chair)
		var cards := 0
		if player >= 0:
			cards = view.table.tricks[player] * CardTable.CHAIRS if batak else view.table.taken[player]
		_stack(_won[chair], cards)

## El bitti: kazananın önünden konfeti fışkırır.
func _cheer(view: Dictionary) -> void:
	for player: int in view.winners:
		var at := to_global(_hand(view.chairs[player]).origin + Vector3.UP * 0.1)
		Particles.confetti(self, at, 40, Vector3.UP, 3.2)
		Particles.burst(self, at, 10, 1.0, Particles.star_mesh(0.07), GOLD, 2.4, 3.0)

func _process(delta: float) -> void:
	for paper: Paper in _papers.values():
		_move(paper, delta)
	if _leaving.is_empty():
		return
	for paper: Paper in _leaving.duplicate():
		_move(paper, delta)
		paper.wait -= delta
		if paper.wait > 0.0 or paper.age < FLY:
			continue
		if paper.to == paper.home:
			paper.node.queue_free()
			_leaving.erase(paper)
		else:
			paper.from = paper.to
			paper.to = paper.home
			paper.age = 0.0
	if _leaving.is_empty():
		_tally()

func _move(paper: Paper, delta: float) -> void:
	if paper.age >= FLY:
		paper.node.transform = paper.to
		return
	paper.age += delta
	paper.node.visible = paper.age > 0.0
	var way := smoothstep(0.0, 1.0, paper.age / FLY)
	paper.node.transform = paper.from.interpolate_with(paper.to, way)
	paper.node.position.y += ARC * 4.0 * way * (1.0 - way)
