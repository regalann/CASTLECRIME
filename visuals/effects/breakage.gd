class_name Breakage
extends RefCounted
## Kırılan eşyadan ve vitrinden uçan parçalar.

const GLASS := Color(0.72, 0.95, 1.0, 0.8)
const PANE := Vector2(0.80, 0.76)   # m, vitrin camının yüksekliği ve derinliği; interact/glass_case.gd
## Eşyanın modelindeki iki ana renk. Burada olmayan her kırılgan eşya mermer beyazıdır.
const MARBLE: Array[Color] = [Color("ebe6da"), Color("cfcabe")]
const COLORS: Dictionary[StringName, Array] = {
	&"vase_porcelain": [Color("e7e3d7"), Color("4388d2")], &"vase_tall": [Color("2ea893"), Color("c79529")],
	&"globe": [Color("3c79bb"), Color("975640")], &"hand_mirror": [Color("b5ebf7"), Color("ffc335")],
	&"mantel_clock": [Color("975640"), Color("e4dfd4")], &"grandfather_clock": [Color("96563f"), Color("c79529")],
	&"jewel_egg": [Color("2b487e"), Color("ffc335")],
}

## `broken`: `tag` ve `size` alanı olan eşya gövdesi.
static func item(parent: Node, broken: Node3D) -> void:
	var size: Vector3 = broken.get(&"size")
	scatter(parent, broken.global_position + Vector3.UP * size.y * 0.5, size, broken.get(&"tag"))

## `size` ölçüsündeki eşya, ortası `middle` iken kendi renginde parçalanır.
static func scatter(parent: Node, middle: Vector3, size: Vector3, tag: StringName) -> void:
	var piece := clampf(size.length() * 0.24, 0.07, 0.24)
	var colors: Array = COLORS.get(tag, MARBLE)
	_shards(parent, middle, size, 14, piece, Particles.matte(colors[0]))
	_shards(parent, middle, size, 9, piece * 0.7, Particles.matte(colors[1]))

## `case`: vitrinin noktası; camın tabanındadır. Cam, içindeki eşya sayısı kadar uzundur.
static func glass(parent: Node, case: Node3D) -> void:
	var loot: Array = case.get(&"settings").get("loot", [])
	var size := Vector3(0.3 + 0.5 * maxi(loot.size(), 1), PANE.x, PANE.y)
	shatter(parent, case.global_transform * Vector3(0, size.y * 0.5, 0), size)

static func shatter(parent: Node, middle: Vector3, size: Vector3) -> void:
	_shards(parent, middle, size, 26, 0.24, Particles.glow(GLASS))
	_shards(parent, middle, size, 30, 0.12, Particles.glow(GLASS))
	Particles.burst(parent, middle, 14, 0.8, Particles.star_mesh(0.14), Color("ecfbff"), 2.4, 2.0)

static func _shards(parent: Node, at: Vector3, room: Vector3, amount: int, size: float, paint: Material) -> void:
	var p := Particles.burst(parent, at, amount, 1.0, Particles.shard_mesh(size), Color.WHITE, 3.0, 9.0)
	p.material_override = paint
	p.process_material = Particles.keep([&"shards", room], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material.duplicate()
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		m.emission_box_extents = room * 0.4
		m.particle_flag_rotate_y = true
		m.scale_min = 0.4
		return m)
