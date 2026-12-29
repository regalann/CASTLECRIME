class_name Trophies
extends Node3D
## Hatıra duvarı: geçilen her şatodan bir parça, `trophy_wall` modelinin gözlerinde. Soygundan dönünce yeni parça
## herkes üsse yerleştikten sonra yerine düşer ve bir süre parlar, görülmeden kaçmasın.

const MODEL := "res://assets/hideout/trophy_%s.glb"
const ARRIVES := 2.5     # sn, üs açıldıktan sonra yeni parçanın gelişi
const APART := 0.45      # sn, iki yeni parça arası
const DROP := 0.45       # m, bu kadar öndeki havadan yerine girer
const FALL := 0.4        # sn
const PROUD := 25.0      # sn, yeni parça bu kadar parlar
const GOLD := Color("ffe27a")

## Bu makinede en son kaç parçayla görüldüğü; üs her dönüşte baştan kurulur.
static var seen := -1

var pieces: Array[Node3D] = []

var _slots: Array[Transform3D] = []

## `hideout_changed`in taşıdığına göre kaç şatonun geçildiği.
static func passed(state: Dictionary) -> int:
	return state.get("passed", int(state.get("open", 1)) - 1)

func setup(_layout: LevelLayout, _theme: CastleTheme) -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION]):
		if marker.tag == &"trophies" and marker.model:
			for i in Castles.count():
				var slot := marker.model.find_child("slot_%d" % (i + 1), true, false) as Node3D
				if slot:
					_slots.append((global_transform.affine_inverse() * slot.global_transform).orthonormalized())

## Üs kurulunca bir kez, sonra her haberde.
func show_state(state: Dictionary) -> void:
	var count := mini(passed(state), _slots.size())
	if seen < 0 or count < seen:
		seen = count
	while pieces.size() > count:
		pieces.pop_back().queue_free()
	for i in range(pieces.size(), count):
		var piece := (load(MODEL % Castles.for_day(i + 1).id) as PackedScene).instantiate() as Node3D
		add_child(piece)
		piece.transform = _slots[i]
		pieces.append(piece)
		if i >= seen:
			_arrive(piece, ARRIVES + (i - seen) * APART)
	seen = count

func _arrive(piece: Node3D, delay: float) -> void:
	var home := piece.position
	piece.hide()
	piece.position += piece.basis.z * DROP
	var way := piece.create_tween()
	way.tween_interval(delay)
	way.tween_callback(piece.show)
	way.tween_property(piece, ^"position", home, FALL).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	way.tween_callback(func() -> void:
		var middle := to_global(home) + Vector3.UP * 0.18
		Particles.flash(self, middle, 0.42, GOLD)
		Particles.burst(self, middle, 14, 1.0, Particles.star_mesh(0.07), GOLD, 2.2, 3.0)
		_glint(piece))

func _glint(piece: Node3D) -> void:
	var stars := Particles.make(5, 1.0, Particles.star_mesh(0.06), GOLD)
	var m: ParticleProcessMaterial = stars.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.2
	m.gravity = Vector3.ZERO
	stars.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	piece.add_child(stars)
	stars.position = Vector3(0.0, 0.18, 0.1)
	var way := stars.create_tween()
	way.tween_interval(PROUD)
	way.tween_callback(func() -> void: stars.emitting = false)
	way.tween_interval(1.5)
	way.tween_callback(stars.queue_free)
