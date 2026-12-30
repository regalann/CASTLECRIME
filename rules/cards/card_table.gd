class_name CardTable
extends Node
## Üsteki kâğıt masası: kim oturuyor, ne oynanıyor, sıra kimde. Host oynatır, her makineye yalnızca o oyuncunun
## görebildiğini yollar. World sahnesindedir, geceler arasında kaybolmaz. Sandalye ve ekran ask() çağırır,
## changed'i dinler.

## view değişti.
signal changed

const CHAIRS := 4
const EMPTY := 0
## Boş sandalyeye oturan misafir hayvan.
const GUEST := -1
## Oyun -> en az kaç kişiyle oynanır; eksikleri misafirler tamamlar.
const GAMES: Dictionary[StringName, int] = { &"pisti": 2, &"batak": Batak.PLAYERS }
const GUEST_THINKS := 1.2     # sn
## Bu kadar dalan oyuncunun yerine misafir gibi oynanır, masa kilitlenmesin.
const PLAYER_THINKS := 30.0   # sn

## Bu makinenin gördüğü masa:
## seats: sandalye -> oyuncu kimliği, EMPTY ya da GUEST; wins: {kimlik: bu üste kazandığı el};
## step: ask()'in kendisi yollar; game: "" ya da GAMES'teki ad. Oyun varken ayrıca chairs: oyundaki sıra -> sandalye; turn: sıradaki oyuncu, bitince -1;
## counts: ellerindeki kâğıt sayısı; scores; winners; me: benim sıram, izliyorsam -1; hand ve moves: benim elim ve
## şu an yapabileceğim hamleler; table: oyunun kendi masası (Pisti.table, Batak.table).
var view := {}

var _seats: Array[int] = [EMPTY, EMPTY, EMPTY, EMPTY]
var _wins: Dictionary[int, int] = {}
var _name := &""
var _game: CardGame
var _chairs: Array[int] = []
var _thought := 0.0
## Her elde ve hamlede artar. İstek, oyuncunun gördüğü adımı taşır; çift tıklanan ya da geç varan hamle başka bir
## hamle sanılmasın.
var _step := 0
## Masası kurulmuş makineler; ötekilere daha gönderilmez.
var _watchers: Array[int] = []
## Oyunun ortasında bağlantısı kopan -> sandalyesi; dönerse elini misafirden geri alır.
var _dropped: Dictionary[int, int] = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.player_rejoined.connect(_on_player_rejoined)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	ask(&"look")


## what: "sit" (value: sandalye), "stand", GAMES'teki bir ad (oyunu başlatır), "play" (value: view.moves'tan biri),
## "look" (masayı bana gönder; düğüm kurulunca kendisi ister). Olmayacak istek yok sayılır.
func ask(what: StringName, value := 0) -> void:
	if _is_host():
		answer(multiplayer.get_unique_id(), what, value, view.get("step", _step))
	elif multiplayer.has_multiplayer_peer() \
			and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_asked.rpc_id(MultiplayerPeer.TARGET_PEER_SERVER, what, value, view.get("step", 0))


func _process(delta: float) -> void:
	if _game == null or _game.is_over() or not _is_host():
		return
	_thought += delta
	if _thought >= (GUEST_THINKS if _seats[_chairs[_game.turn]] == GUEST else PLAYER_THINKS):
		_play(_game.suggest())
		_send_all()


@rpc("any_peer", "call_remote", "reliable")
func _asked(what: StringName, value: int, step: int) -> void:
	if _is_host():
		answer(multiplayer.get_remote_sender_id(), what, value, step)


@rpc("authority", "call_remote", "reliable")
func _show(new_view: Dictionary) -> void:
	view = new_view
	changed.emit()


func _is_host() -> bool:
	return multiplayer.has_multiplayer_peer() and multiplayer.is_server()


## Host'ta: ask() ile aynı istek, bir oyuncu adına. Sandalyeye oturup kalkmak gibi zaten host'ta karar verilen işler için.
func answer(peer_id: int, what: StringName, value := 0, step := _step) -> void:
	if what == &"look":
		if not _watchers.has(peer_id):
			_watchers.append(peer_id)
		_send(peer_id)
	elif (what != &"play" or step == _step) and _do(peer_id, what, value):
		_send_all()


func _do(peer_id: int, what: StringName, value: int) -> bool:
	var chair := _seats.find(peer_id)
	if what == &"sit":
		if chair >= 0 or value < 0 or value >= CHAIRS or _seats[value] > EMPTY:
			return false
		_seats[value] = peer_id
		return true
	if chair < 0:
		return false
	match what:
		&"stand":
			_stand(chair)
		&"play":
			return _game != null and not _game.is_over() and _chairs[_game.turn] == chair and _play(value)
		_:
			return GAMES.has(what) and (_game == null or _game.is_over()) and _start(what)
	return true


func _start(game: StringName) -> bool:
	_dropped.clear()
	for chair in CHAIRS:
		if _seats[chair] == GUEST:
			_seats[chair] = EMPTY
	for chair in CHAIRS:
		if CHAIRS - _seats.count(EMPTY) < GAMES[game] and _seats[chair] == EMPTY:
			_seats[chair] = GUEST
	_chairs.assign(range(CHAIRS).filter(func(chair: int) -> bool: return _seats[chair] != EMPTY))
	var first := _rng.randi_range(0, _chairs.size() - 1)
	_game = Pisti.new(_chairs.size(), _rng, first) if game == &"pisti" else Batak.new(_rng, first)
	_name = game
	_step += 1
	_thought = 0.0
	return true


func _play(move: int) -> bool:
	if not _game.play(move):
		return false
	_step += 1
	_thought = 0.0
	for player in _game.winners():
		var peer_id := _seats[_chairs[player]]
		_wins[peer_id] = _wins.get(peer_id, 0) + 1
	return true


## Oyunun ortasında kalkanın elini bir misafir sürdürür; oynayan kimse kalmadıysa oyun biter.
func _stand(chair: int) -> void:
	_seats[chair] = GUEST if _game and _chairs.has(chair) else EMPTY
	if _seats.max() <= EMPTY:
		_clear()


func _clear() -> void:
	_seats.fill(EMPTY)
	_dropped.clear()
	_game = null
	_name = &""


func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase != EventBus.Phase.LOBBY and _is_host():
		_clear()
		_send_all()


func _on_peer_disconnected(peer_id: int) -> void:
	_watchers.erase(peer_id)
	if not _is_host():
		return
	var chair := _seats.find(peer_id)
	if _do(peer_id, &"stand", 0):
		if _seats[chair] == GUEST:
			_dropped[peer_id] = chair
		_send_all()


## Dönenin kimliği değişmiştir: kazandıkları ve yeri boş durduysa sandalyesi yeni kimliğine geçer.
func _on_player_rejoined(old_id: int, new_id: int) -> void:
	if not _is_host():
		return
	if _wins.has(old_id):
		_wins[new_id] = _wins[old_id]
		_wins.erase(old_id)
	var chair: int = _dropped.get(old_id, -1)
	_dropped.erase(old_id)
	if chair >= 0 and _seats[chair] == GUEST and not _seats.has(new_id):
		_seats[chair] = new_id
	_send_all()


## Kopan oyuncu soygunu da bitirdiyse o haber, ayrılığından önce gelir: odada olmayana gönderilmez.
func _send_all() -> void:
	var here := multiplayer.get_peers()
	for peer_id in _watchers:
		if peer_id == multiplayer.get_unique_id() or peer_id in here:
			_send(peer_id)


func _send(peer_id: int) -> void:
	var out := { "seats": _seats.duplicate(), "wins": _wins.duplicate(), "game": _name, "step": _step }
	if _game:
		var me := _chairs.find(_seats.find(peer_id))
		out.merge({
			"chairs": _chairs.duplicate(), "turn": _game.turn, "scores": _game.scores(), "winners": _game.winners(),
			"counts": _game.hands.map(func(cards: Array) -> int: return cards.size()), "table": _game.table(),
			"me": me, "hand": _game.hand(me) if me >= 0 else [],
			"moves": _game.moves() if me >= 0 and me == _game.turn else [],
		})
	if peer_id == multiplayer.get_unique_id():
		_show(out)
	else:
		_show.rpc_id(peer_id, out)
