class_name StationPiece
extends Interactable
## Üste bir durağın üstünde duran, E ile kullanılan şey. Boy istemez: cüce de her şeyi seçer.
## Olmayacak isteği rules/ yok sayar, nedeni öneride yazar.

const EASE := 14.0   # /sn, bakılınca kalkması
const POP := 0.35    # sn, değişince yaylanması

var stations: Stations
var _model := Node3D.new()
var _middle := 0.15  # m, nişan alınan yükseklik
var _popping: Tween

func _init() -> void:
	add_child(_model)

func _process(delta: float) -> void:
	var up := InteractTuning.STATION_LIFT if hub.input.aimed == key else 0.0
	_model.position.y = lerpf(_model.position.y, up, 1.0 - exp(-EASE * delta))

## Kasada, basamaklarda ya da aletlerde bir şey değişti. sudden: üs yeni kuruldu, canlandırma ve ses yok.
func refresh(_sudden: bool) -> void:
	pass

## Türün önerisi; şu an kullanılacak bir şey yoksa null.
func _offer() -> InteractOffer:
	return null

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var at := to_global(Vector3(0.0, _middle, 0.0))
	if InteractRules.flat_distance(body.global_position, at) > InteractTuning.STATION_ARM + slack \
			or absf(body.global_position.y - global_position.y) > InteractTuning.STATION_DROP \
			or InteractRules.out_of_sight(body, at):
		return null
	var o := _offer()
	return o.aimed(at, InteractTuning.AIM_STATION) if o else null

func _show(model: Node3D) -> void:
	_model.add_child(model)
	_middle = ItemCatalog.bounds(model).get_center().y

func _pop(sound: StringName) -> void:
	hub.play(sound, global_position)
	if _popping:
		_popping.kill()
	_model.scale = Vector3(1.25, 0.6, 1.25)
	_popping = create_tween()
	_popping.tween_property(_model, ^"scale", Vector3.ONE, POP).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
