class_name HatPiece
extends StationPiece
## Askıdaki şapka. Eksilmez, aynısını birkaç kişi takabilir; kimin başında ne olduğunu oyuncu listesi tutar
## (`Net.players[...].hat`). Birisi takınca sıçrar.

const ABOVE_KNOB := 0.05  # m, bandananın ortası askının topuzunun içinde kalır, oraya bakış ulaşmaz

var hat: int  # ThiefView.HATS'taki sırası
var _wearers := 0

func _init(p_hat: int) -> void:
	super()
	hat = p_hat
	_show((load("res://assets/characters/%s.glb" % ThiefView.HATS[hat]) as PackedScene).instantiate())
	_middle = maxf(_middle, ABOVE_KNOB)

func _ready() -> void:
	_wearers = _count()
	EventBus.lobby_changed.connect(_on_lobby_changed)

func _on_lobby_changed() -> void:
	var now := _count()
	if now > _wearers:
		_pop(&"item/pick_soft")
	_wearers = now

func _count() -> int:
	return Net.players.values().filter(func(p: NetPlayer) -> bool: return p.hat == hat).size()

## Zaten taktığı şapka önerilmez.
func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if Net.players.has(body.peer_id) and Net.players[body.peer_id].hat == hat:
		return null
	return super(body, slack)

func _offer() -> InteractOffer:
	return InteractOffer.new(InteractOffer.WEAR, StringName(ThiefView.HATS[hat].to_upper()))

func perform(peer_id: int) -> void:
	EventBus.hat_requested.emit(peer_id, hat)
