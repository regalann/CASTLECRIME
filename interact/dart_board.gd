class_name DartBoard
extends Interactable
## Dart tahtası: çizginin arkasında E üç ok verir. Ok elindeyken yalnızca ne yapacağını söyler, atmak sol tıktır.

var darts: Darts

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	if not darts.is_near(body, slack):
		return null
	var mine := darts.thrower == body.peer_id
	if mine and darts.darts_left() == 0:
		return null
	var o := InteractOffer.new(InteractOffer.THROW_DART, StringName("DARTS_%d" % darts.darts_left())) if mine \
			else InteractOffer.new(InteractOffer.TAKE, &"DARTS")
	o.passive = mine
	if darts.thrower and not mine:
		o.block(InteractOffer.DART_TURN)
	elif not darts.is_behind_line(body):
		o.block(InteractOffer.BEHIND_LINE)
	return o.aimed(global_position, InteractTuning.AIM_BOARD)

func perform(peer_id: int) -> void:
	darts.take(peer_id)
