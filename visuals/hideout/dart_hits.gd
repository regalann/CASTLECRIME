class_name DartHits
extends Node3D
## Dart tahtasına saplanan ok: puanı tahtanın tepesinde, çerçevenin dışında yazar; yüksek puan daha büyük ve altın
## rengidir. Tam ortada iki yanından konfeti fışkırır. Tahtanın önü hep açık kalır: saplanan oklar ve halkalar okunsun
## diye isabetin yerinden yalnızca bir tutam toz çıkar, yeni puan eskisinin yerine geçer.

const BULL := 50
const GREAT := 40          # bu ve üstü altın rengi yazılır
const BEST := 60.0
const SMALL := 0.22        # m, 1 puanın harfi
const BIG := 0.30          # m, 60 puanınki
const FRAME := Vector2(0.54, 0.57)   # m, tahtanın ortasından çerçevenin yanına ve tepesine
const GAP := 0.08          # m, çerçeveyle yazı arası
const POP := 0.10          # m, belirirken yükselmesi
const LIFE := 1.3          # sn
const DUST := Color(0.86, 0.78, 0.66, 0.5)
const PLAIN := Color("fff6e0")
const GOLD := Color("ffc93c")

## Tahtanın ortası; X'i sağa, Z'si oyuncuya bakar.
var _board := Transform3D.IDENTITY
var _found := false
var _number: MeshInstance3D

func setup(_layout: LevelLayout, _theme: CastleTheme) -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION]):
		if marker.tag == &"dart":
			var bull := marker.model.find_child("bull", true, false) as Node3D if marker.model else null
			_board = Transform3D(marker.global_basis.orthonormalized(), (bull if bull else marker as Node3D).global_position)
			_found = true
	# Dartı etkileşim masası oynatır; ok saplanınca her makinede stuck(yer, puan) yayar.
	for hub in get_tree().root.find_children("*", "Interaction", true, false):
		var darts: Variant = hub.get(&"darts")
		if darts is Object and (darts as Object).has_signal(&"stuck"):
			(darts as Object).connect(&"stuck", show_hit)

func show_hit(at: Vector3, points: int) -> void:
	if points <= 0 or not _found:
		Particles.puff(self, at, 5, 0.18, DUST, 0.7)
		return
	Particles.puff(self, at, 3, 0.06, DUST, 0.5, _board.basis.z)
	_write(points)
	if points == BULL:
		for side: float in [-1.0, 1.0]:
			Particles.confetti(self, _board * Vector3(side * (FRAME.x + 0.14), 0.0, 0.10), 14, _board.basis * Vector3(side * 0.10, 1.0, 0.05).normalized(), 2.6, 9.0)

func _write(points: int) -> void:
	if is_instance_valid(_number):
		_number.queue_free()
	var number := MeshInstance3D.new()
	_number = number
	number.mesh = MoodSign.letter(str(points))
	number.material_override = Particles.matte(GOLD if points >= GREAT else PLAIN)
	number.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(number)
	var tall := lerpf(SMALL, BIG, minf(points / BEST, 1.0))
	number.global_transform = _board * Transform3D(Basis.IDENTITY, Vector3(0.0, FRAME.y + GAP + tall / 2.0, 0.05))
	number.scale = Vector3.ONE * 0.01
	var place := number.position
	number.position = place - Vector3.UP * POP
	var way := number.create_tween()
	way.tween_property(number, ^"scale", Vector3.ONE * tall, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.parallel().tween_property(number, ^"position", place, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.tween_property(number, ^"scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN).set_delay(LIFE - 0.4)
	way.tween_callback(number.queue_free)
