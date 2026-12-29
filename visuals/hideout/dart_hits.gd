class_name DartHits
extends Node3D
## Dart tahtasına saplanan ok: tahtadan küçük bir toz kalkar, puanı isabetin üstünden yükselir. Yüksek puan daha büyük
## ve altın rengidir, tam ortada konfeti de patlar. Iskalayan okun yerinden yalnızca toz çıkar.

const BULL := 50
const GREAT := 40          # bu ve üstü altın rengi yazılır
const BEST := 60.0
const SMALL := 0.17        # m, 1 puanın harfi
const BIG := 0.30          # m, 60 puanınki
const RISE := 0.42         # m
const LIFE := 1.1          # sn
const DUST := Color(0.86, 0.78, 0.66, 0.5)
const PLAIN := Color("fff6e0")
const GOLD := Color("ffc93c")

var _board: LevelMarker

func setup(_layout: LevelLayout, _theme: CastleTheme) -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION]):
		if marker.tag == &"dart":
			_board = marker
	# Dartı etkileşim masası oynatır; ok saplanınca her makinede stuck(yer, puan) yayar.
	for hub in get_tree().root.find_children("*", "Interaction", true, false):
		var darts: Variant = hub.get(&"darts")
		if darts is Object and (darts as Object).has_signal(&"stuck"):
			(darts as Object).connect(&"stuck", show_hit)

func show_hit(at: Vector3, points: int) -> void:
	if points <= 0 or _board == null:
		Particles.puff(self, at, 5, 0.22, DUST, 0.7)
		return
	var out := _board.global_basis.z.normalized()
	Particles.puff(self, at + out * 0.03, 4, 0.18, DUST, 0.8, out)
	_write(at + out * 0.12, points)
	if points >= GREAT:
		Particles.flash(self, at + out * 0.06, 0.28, GOLD)
	if points == BULL:
		Particles.burst(self, at + out * 0.1, 12, 1.0, Particles.star_mesh(0.07), GOLD, 2.4, 3.0)
		Particles.confetti(self, at + out * 0.2, 36, (out + Vector3.UP).normalized(), 3.0)

func _write(at: Vector3, points: int) -> void:
	var number := MeshInstance3D.new()
	number.mesh = MoodSign.letter(str(points))
	number.material_override = Particles.matte(GOLD if points >= GREAT else PLAIN)
	number.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(number)
	number.global_transform = Transform3D(_board.global_basis.orthonormalized(), at)
	number.scale = Vector3.ONE * 0.01
	var tall := lerpf(SMALL, BIG, minf(points / BEST, 1.0))
	var way := number.create_tween()
	way.tween_property(number, ^"scale", Vector3.ONE * tall, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.parallel().tween_property(number, ^"position", number.position + Vector3.UP * RISE, LIFE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	way.tween_property(number, ^"scale", Vector3.ONE * 0.01, 0.18).set_ease(Tween.EASE_IN)
	way.tween_callback(number.queue_free)
