class_name CardGuest
extends Node3D
## Kâğıt masasında boş sandalyeye oturan misafir: Miskin Kedi ya da kaz. Düğüm sandalyenin yerdeki yerine konur,
## +Z'si masaya bakar. Masayı bilmez; kâğıt sayısını ve attığı kâğıdın yerini masa söyler.

const POP_TIME := 0.35     # sn, belirmesi

## Sandalye -> hangisi: ekrandaki yüzlerle aynı sıra (CardArt.draw_guest).
static func is_cat(chair: int) -> bool:
	return chair % 2 == 0

var chair := 0
## CatGuest ya da GooseGuest; ikisinde de cards, grown ve play_card() vardır.
var view: Node3D

func _init(p_chair := 0) -> void:
	chair = p_chair

func _ready() -> void:
	# Canlıların gövdesi -Z'ye bakar.
	var seat := Node3D.new()
	seat.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.UP * SeatPose.SEAT)
	add_child(seat)
	view = CatGuest.new() if is_cat(chair) else GooseGuest.new()
	seat.add_child(view)
	create_tween().tween_property(view, ^"grown", 1.0, POP_TIME).from(0.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func hold_cards(count: int) -> void:
	view.cards.count = count

## Elindeki kâğıt sayısı.
func held() -> int:
	return view.cards.count

## Kâğıt atar: kedi patisiyle iter, kaz gagasıyla bırakır.
func reach_to(point: Vector3) -> void:
	view.play_card(point)

## Bir süre oraya bakar.
func look_at_point(point: Vector3) -> void:
	view.look_at_point(point)
