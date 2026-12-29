class_name SeatPiece
extends Interactable
## Kâğıt masasının sandalyesi: E oturtur, oturanı kaldırır. Misafir hayvan yerini oyuncuya bırakır.

var chair: int
var seats: CardSeats

func _init(p_chair: int) -> void:
	chair = p_chair

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var own := seats.chair_of(body.peer_id)
	if own >= 0:
		if own != chair:
			return null
		var up := InteractOffer.new(InteractOffer.STAND, &"CARD_CHAIR")
		up.anywhere = true
		up.aim_at = global_position
		return up
	var at := to_global(Vector3(0.0, 0.6, 0.0))
	if InteractRules.flat_distance(body.global_position, at) > InteractTuning.DOOR_ARM + slack \
			or absf(body.global_position.y - global_position.y) > 1.0 or InteractRules.out_of_sight(body, at):
		return null
	var o := InteractOffer.new(InteractOffer.SIT, &"CARD_CHAIR")
	if seats.sitter(chair) > CardTable.EMPTY:
		o.block(InteractOffer.SEAT_TAKEN)
	return o.aimed(at, InteractTuning.AIM_SEAT)

func perform(peer_id: int) -> void:
	if seats.is_seated(peer_id):
		seats.stand(peer_id)
	else:
		seats.sit(peer_id, chair)
