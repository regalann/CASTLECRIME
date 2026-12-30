extends TestCase
## Pişti, batak ve üsteki kâğıt masası.

const S := Cards.Suit
const HANDS := 40   # rastgele oynanan el

var rng := RandomNumberGenerator.new()


func before_each() -> void:
	rng.seed = 7


## Bütün kâğıtlar masada, hamleler kurallı ve el her tohumda biter.
func _play_out(game: CardGame, seen: Array[int]) -> void:
	for i in 200:
		if game.is_over():
			return
		var moves := game.moves()
		var move := game.suggest() if rng.randf() < 0.5 else moves[rng.randi_range(0, moves.size() - 1)]
		if not game is Batak or game.stage == Batak.Stage.PLAY:
			seen.append(move)
		if not moves.has(move) or not game.play(move):
			check("kural dışı hamle önerildi: %d" % move, false)
			return
	check("el bitmedi", false)


func _pisti(table: Array[int], hands: Array[Array]) -> Pisti:
	var g := Pisti.new(hands.size(), rng)
	g.hidden.clear()
	g.pile = table
	g.hands = hands
	return g


func test_deck() -> void:
	var deck := Cards.shuffled(rng)
	deck.sort()
	equal("destede her kâğıttan bir tane var", deck, range(52))
	var ten := Cards.of(S.DIAMONDS, 10)
	check("karo onlusu", Cards.suit(ten) == S.DIAMONDS and Cards.rank(ten) == 10)


func test_pisti_captures() -> void:
	var six: Array[int] = [Cards.of(S.HEARTS, 6)]
	var g := _pisti(six, [[Cards.of(S.CLUBS, 6), 1], [Cards.of(S.CLUBS, Cards.JACK), 2]] as Array[Array])
	check("elinde olmayan atılamaz", not g.play(2) and g.turn == 0)
	g.play(Cards.of(S.CLUBS, 6))
	equal("tek kâğıdın aynısı piştidir", [g.last.won, g.scores()], [&"pisti", [10, 0]])
	g.play(2)
	g.play(1)
	equal("tutmayan kâğıt ortada kalır", g.pile, [2, 1])
	g.play(Cards.of(S.CLUBS, Cards.JACK))
	equal("vale ortayı alır ama pişti olmaz", [g.last.won, g.scores()], [&"take", [10, 1]])


func test_jack_on_jack_is_a_double_pisti() -> void:
	var jack: Array[int] = [Cards.of(S.HEARTS, Cards.JACK)]
	var g := _pisti(jack, [[Cards.of(S.CLUBS, Cards.JACK), 1], [2, 3]] as Array[Array])
	g.play(Cards.of(S.CLUBS, Cards.JACK))
	equal("iki vale ve yirmi puan", g.scores(), [22, 0])


func test_jack_alone_takes_one_card() -> void:
	var g := _pisti([5] as Array[int], [[Cards.of(S.CLUBS, Cards.JACK), 1], [2, 3]] as Array[Array])
	g.play(Cards.of(S.CLUBS, Cards.JACK))
	equal("tek kâğıdı valeyle almak pişti değildir", [g.last.won, g.scores()], [&"take", [1, 0]])


func test_pisti_opening() -> void:
	var openings := range(HANDS).map(func(_i: int) -> int: return Cards.rank(Pisti.new(4, rng).pile[0]))
	check("ortada vale açılmaz", not openings.has(Cards.JACK))
	var closed := Pisti.new(2, rng)
	closed.hands[0] = [(closed.pile[0] + 13) % 52, 1]
	closed.play((closed.pile[0] + 13) % 52)
	check("altında kapalı kâğıt varken pişti olmaz, hepsi alınır",
			closed.last.won == &"take" and closed.table().taken[0] == 5)


func test_pisti_ends_with_every_card_taken() -> void:
	for players: int in [2, 3, 4]:
		var good := 0
		for i in HANDS:
			var g := Pisti.new(players, rng, i % players)
			var seen: Array[int] = []
			_play_out(g, seen)
			var taken: Array = g.table().taken
			good += int(seen.size() == 48 and taken.reduce(func(a: int, b: int) -> int: return a + b) == 52
					and not g.winners().is_empty())
		equal("%d kişide bütün kâğıtlar alınır" % players, good, HANDS)
	var tie := Pisti.new(2, rng)
	tie.turn = -1
	tie._taken = [26, 26]
	equal("eşitlikte çoğunluk puanı verilmez", tie.scores(), [0, 0])
	tie._taken = [30, 22]
	equal("çok kâğıt alan üç puan alır", tie.scores(), [3, 0])


func test_bidding() -> void:
	var g := Batak.new(rng, 2)
	check("en az beş denir", g.moves() == [0, 5, 6, 7, 8, 9, 10, 11, 12, 13] and not g.play(4))
	g.play(5)
	g.play(Batak.PASS)
	check("üstüne çıkılır", g.turn == 0 and not g.play(5) and g.play(7))
	g.play(Batak.PASS)
	equal("pas demeyen yeniden konuşur, pas diyen konuşmaz", g.turn, 2)
	g.play(Batak.PASS)
	equal("ihale en çok söyleyende kalır", [g.stage, g.bidder, g.turn], [Batak.Stage.TRUMP, 0, 0])
	g.play(S.HEARTS)
	check("kozu seçen başlar, kozla başlayamaz", g.turn == 0
			and g.moves().all(func(card: int) -> bool: return Cards.suit(card) != S.HEARTS))
	var passed := Batak.new(rng, 1)
	for i in 4:
		passed.play(Batak.PASS)
	equal("herkes pas derse ilk konuşana dörtle kalır", [passed.bidder, passed.bids[1]], [1, Batak.FORCED_BID])


func test_tricks() -> void:
	var g := Batak.new(rng)
	g.stage = Batak.Stage.PLAY
	g.trump = S.SPADES
	g.bidder = 0
	g.bids = [5, 0, 0, 0]
	var heart := func(rank: int) -> int: return Cards.of(S.HEARTS, rank)
	var spade := func(rank: int) -> int: return Cards.of(S.SPADES, rank)
	var club := Cards.of(S.CLUBS, 3)
	g.hands = [[heart.call(9), club], [heart.call(4), heart.call(12), club + 1], [spade.call(2), spade.call(8), club + 2],
			[heart.call(14), heart.call(2), spade.call(14)]] as Array[Array]
	g.play(heart.call(9))
	equal("geçebilen geçmek zorunda", g.moves(), [heart.call(12)])
	g.play(heart.call(12))
	equal("rengi olmayan koz çakar", g.moves(), [spade.call(2), spade.call(8)])
	g.play(spade.call(2))
	equal("koz çakılınca renge uymak yeter", g.moves(), [heart.call(14), heart.call(2)])
	g.play(heart.call(14))
	equal("eli koz alır, alan başlar", [g.last.winner, g.turn, g.tricks, g.broken], [2, 2, [0, 0, 1, 0], true])
	check("koz çakıldıktan sonra kozla başlanır", g.moves().has(spade.call(8)))


func test_batak_scores() -> void:
	var g := Batak.new(rng)
	g.turn = -1
	g.bidder = 1
	g.bids = [0, 6, 5, 0]
	g.tricks = [4, 7, 2, 0]
	equal("tutan söylediğini alır, el alamayan batar", g.scores(), [4, 6, 2, -6])
	equal("kazanan", g.winners(), [1])
	g.tricks = [5, 5, 2, 1]
	equal("tutamayan söylediğini kaybeder", g.scores(), [5, -6, 2, 1])


func test_batak_ends_after_thirteen_tricks() -> void:
	var good := 0
	for i in HANDS:
		var g := Batak.new(rng, i % 4)
		var seen: Array[int] = []
		_play_out(g, seen)
		seen.sort()
		good += int(seen == range(52) and g.tricks.reduce(func(a: int, b: int) -> int: return a + b) == 13)
	equal("her elde bütün kâğıtlar oynanır", good, HANDS)


## İki makine: ikisi de oturur, sonra istemci kalkıp izler.
func test_table_shows_only_your_own_hand() -> void:
	var tables: Array[CardTable] = []
	var sides: Array[SubViewport] = []
	var port := 0
	for side: String in ["Host", "Client"]:
		var root := SubViewport.new()
		root.name = side
		add_child(root)
		get_tree().set_multiplayer(SceneMultiplayer.new(), root.get_path())
		var peer := ENetMultiplayerPeer.new()
		var error := peer.create_server(port) if side == "Host" else peer.create_client("127.0.0.1", port)
		check("%s bağlandı" % side, error == OK)
		port = peer.host.get_local_port()
		root.multiplayer.multiplayer_peer = peer
		sides.append(root)
	var client := sides[1].multiplayer.get_unique_id()
	check("istemci odada", await _until(func() -> bool: return client in sides[0].multiplayer.get_peers()))
	for root in sides:
		var t := CardTable.new()
		t.name = "CardTable"
		root.add_child(t)
		tables.append(t)
	var host := tables[0]
	var guest := tables[1]
	check("gelen masayı sorup görür", await _until(func() -> bool: return guest.view.has("seats")))
	host.ask(&"batak")
	check("oturmadan oyun başlatılmaz", host.view.game == &"")
	host.answer(1, &"sit", 1)
	guest.ask(&"sit", 1)
	guest.ask(&"sit", 2)
	check("dolu sandalyeye oturulmaz", await _until(func() -> bool: return guest.view.seats == [0, 1, client, 0]))
	host.ask(&"batak")
	equal("boş sandalyelere misafir oturur", host.view.seats, [CardTable.GUEST, 1, client, CardTable.GUEST])
	check("oyun istemciye ulaşır", await _until(func() -> bool: return guest.view.game == &"batak"))
	check("herkes yalnızca kendi elini görür", guest.view.me == 2 and guest.view.hand == host._game.hand(2)
			and host.view.hand == host._game.hand(1) and not guest.view.table.has("hands"))
	check("sırası gelmeyenin hamlesi yok", (guest.view.moves as Array).is_empty() == (host._game.turn != 2))
	guest.ask(&"stand")
	check("kalkanın elini misafir sürdürür", await _until(func() -> bool: return host._seats[2] == CardTable.GUEST))
	check("izleyen el görmez", await _until(func() -> bool: return guest.view.me == -1) and guest.view.hand == [])
	for i in 100:
		host._process(CardTable.PLAYER_THINKS)
	check("dalan oyuncu masayı kilitlemez", host._game.is_over() and not host.view.winners.is_empty())
	check("kazanan yazılır", not host.view.wins.is_empty())
	host.ask(&"pisti")
	check("yeni el başlar", host.view.game == &"pisti" and host.view.counts == [4, 4])
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	check("yola çıkınca masa boşalır", host.view.game == &"" and host.view.seats == [0, 0, 0, 0])
	for root in sides:
		root.multiplayer.multiplayer_peer.close()
		root.multiplayer.multiplayer_peer = null


## Geride kalanlar zindandayken kopan arkadaş soygunu da bitirir: bu haber masaya, onun ayrılığından önce gelir.
func test_a_lost_player_gets_no_news() -> void:
	var t := CardTable.new()
	add_child(t)
	t.answer(1, &"sit", 0)
	t._watchers.append(5)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 1)
	equal("masa boşalır", t.view.seats, [0, 0, 0, 0])


func test_a_returning_player_gets_the_hand_back() -> void:
	var t := CardTable.new()
	add_child(t)
	t.answer(1, &"sit", 0)
	t.answer(5, &"sit", 2)
	t.answer(1, &"pisti")
	t._wins[5] = 3
	t._on_peer_disconnected(5)
	equal("kopanın yerine misafir oynar", t.view.seats, [1, 0, CardTable.GUEST, 0])
	EventBus.player_rejoined.emit(5, 9)
	equal("dönen yerine ve kazandıklarına kavuşur", [t.view.seats, t.view.wins], [[1, 0, 9, 0], { 9: 3 }])
	t._on_peer_disconnected(9)
	t.answer(7, &"sit", 2)
	EventBus.player_rejoined.emit(9, 11)
	equal("yeri dolduysa ayakta kalır", t.view.seats, [1, 0, 7, 0])
	t._on_peer_disconnected(7)
	t.answer(1, &"stand")
	equal("oynayan kalmayınca oyun biter", [t.view.game, t.view.seats], [&"", [0, 0, 0, 0]])


## Koz seçerken çift tıklayanın ikinci isteği, aynı sayılı kâğıdı atmasın.
func test_a_double_click_plays_once() -> void:
	var t := CardTable.new()
	add_child(t)
	t.answer(1, &"sit", 0)
	t.answer(1, &"batak")
	var g: Batak = t._game
	g.stage = Batak.Stage.TRUMP
	g.bidder = 0
	g.turn = 0
	g.hands[0][0] = S.HEARTS  # 1: koz seçerken kupa, oyunda maça üçlüsü
	var seen: int = t.view.step
	t.answer(1, &"play", S.HEARTS, seen)
	t.answer(1, &"play", S.HEARTS, seen)
	check("yalnızca koz seçildi", g.trump == S.HEARTS and g.trick.is_empty())
	t.answer(1, &"play", S.HEARTS, t.view.step)
	equal("yeni masayı görenin hamlesi işler", g.trick, [S.HEARTS])


func _until(condition: Callable) -> bool:
	for i in 300:
		if condition.call():
			return true
		await get_tree().process_frame
	return false
