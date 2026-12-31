class_name CastleModel
extends Node3D
## Üssün harita masasındaki şato maketi. `CastleModel.of(gün)` kurar, masaya koyan yerini verir; tabanı 30 x 30 cm'dir,
## y = 0'da durur, önü +Z'ye bakar. Kapalı şatonun üstünde bez vardır, seçilenin pencereleri ve çıtası yanar,
## soyulmuş olanın önünde altın durur. Hâlini `EventBus.hideout_changed`den kendisi öğrenir.

enum Look { COVERED, OPEN, CHOSEN }

## Şatonun önünde duran bekçi ve boyu (m).
const GUARDS: Dictionary[StringName, Array] = {
	&"cat_castle": ["res://assets/characters/cat_sleeping.glb", 0.026], &"goose_manor": ["res://assets/characters/goose_captain.glb", 0.052],
	&"clock_tower": ["res://assets/characters/cuckoo.glb", 0.050], &"portrait_house": ["res://assets/characters/ghost.glb", 0.052],
	&"opera_castle": ["res://assets/decor/cello.glb", 0.056], &"pirate_fort": ["res://assets/characters/parrot.glb", 0.048],
	&"ice_castle": ["res://assets/characters/penguin.glb", 0.046], &"toy_castle": ["res://assets/characters/toy_soldier.glb", 0.058],
	&"alchemist_castle": ["res://assets/characters/mimic.glb", 0.034], &"dragon_castle": ["res://assets/characters/dragon.glb", 0.050],
}
const GUARD_AT := Vector2(0.088, 0.112)    # m, x ve z
const COINS_AT := Vector2(-0.092, 0.114)
const LOCK_AT := Vector3(0.0, 0.012, 0.150)
const FLAG := 0.030        # m, flamanın eni
const DIM := 0.12          # yanmayan pencerenin ışığı
const LIT := 2.4
const SWEEP := 0.9         # sn, örtünün uçup gitmesi

var day := 1
var theme: CastleTheme
var look := Look.OPEN: set = set_look
var robbed := false:
	set(value):
		robbed = value
		if _coins:
			_coins.visible = robbed

var _castle := Node3D.new()
var _cover := MeshInstance3D.new()
var _coins: MeshInstance3D
var _lock: MeshInstance3D
var _glass: StandardMaterial3D
var _gilt := StandardMaterial3D.new()
var _lamp := OmniLight3D.new()

static func of(castle_day: int) -> CastleModel:
	var model := CastleModel.new()
	model.day = castle_day
	model.name = "CastleModel%d" % castle_day
	model.theme = CastleThemes.for_day(castle_day)
	model._build(DistantCastle.plan_of(castle_day))
	return model

func _ready() -> void:
	EventBus.hideout_changed.connect(show_state.bind(false))

## `state`: `EventBus.hideout_changed`in taşıdığı. `sudden` ise örtü uçmaz, yalnızca kalkar.
## Üs kurulurken haber çoktan geçmiş olur; masaya koyan bunu bir kez kendisi çağırır.
func show_state(state: Dictionary, sudden: bool) -> void:
	var open: int = state.get("open", 1)
	# Kapısı eşya isteyen şatonun sırası gelmiştir ama daha açılmaz: örtüsünün önünde asma kilit durur.
	var barred: bool = day == open and not (state.get("needs", []) as Array).is_empty()
	robbed = day <= Trophies.passed(state)
	_lock.visible = barred
	var was_covered := look == Look.COVERED
	look = Look.COVERED if day > open or barred else (Look.CHOSEN if day == state.get("castle", 0) else Look.OPEN)
	if was_covered and look != Look.COVERED and not sudden and is_inside_tree():
		_sweep()

func set_look(value: Look) -> void:
	look = value
	_cover.visible = value == Look.COVERED
	_castle.visible = value != Look.COVERED
	var lit := value == Look.CHOSEN
	_glass.emission_energy_multiplier = LIT if lit else DIM
	_gilt.emission_energy_multiplier = 0.9 if lit else 0.0
	_lamp.visible = lit

func _build(plan: LevelLayout) -> void:
	var shape := CastleModelMesh.new(plan, theme)
	add_child(_part(shape.base(), LowPoly.paint()))
	_gilt.albedo_color = CastleModelMesh.RIM
	_gilt.roughness = 0.45
	_gilt.emission_enabled = true
	_gilt.emission = theme.flame
	add_child(_part(shape.rim(), _gilt))
	add_child(_castle)
	_castle.add_child(_part(shape.castle(), LowPoly.paint()))
	_glass = lit_glass(theme)
	_castle.add_child(_part(shape.panes(), _glass))
	_castle.add_child(_flag(shape.flag_foot()))
	var figure := _guard()
	_castle.add_child(figure)
	_coins = _part(_coin_mesh(), LowPoly.paint())
	_coins.position = Vector3(COINS_AT.x, CastleModelMesh.LAND, COINS_AT.y)
	_coins.visible = robbed
	_castle.add_child(_coins)
	_lamp.light_color = theme.flame
	_lamp.light_energy = 0.35
	_lamp.omni_range = 0.45
	_lamp.position = Vector3(0.0, 0.20, 0.14)
	add_child(_lamp)
	_cover.mesh = shape.cover(Vector3(GUARD_AT.x, CastleModelMesh.LAND + float(GUARDS[theme.id][1]) + 0.006, GUARD_AT.y))
	_cover.material_override = LowPoly.earth()
	add_child(_cover)
	_lock = _part(_lock_mesh(), LowPoly.paint())
	_lock.position = LOCK_AT
	_lock.hide()
	add_child(_lock)
	set_look(look)

## Uzaktan görünen şato.
class Afar extends Node3D:
	var gate := Vector3.ZERO   # kapısının önü

## Pencereleri yanar, tabanı yoktur. `size` uzun yanı (m).
static func from_afar(castle_day: int, size: float) -> Afar:
	var castle := CastleThemes.for_day(castle_day)
	var shape := CastleModelMesh.new(DistantCastle.plan_of(castle_day), castle)
	var out := Afar.new()
	out.gate = (shape.gate() - Vector3.UP * CastleModelMesh.LAND) * size / CastleModelMesh.CASTLE
	for lit: bool in [false, true]:
		var part := _part(shape.panes() if lit else shape.keep(), lit_glass(castle) if lit else LowPoly.paint())
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.scale = Vector3.ONE * size / CastleModelMesh.CASTLE
		part.position.y = -CastleModelMesh.LAND * part.scale.y
		out.add_child(part)
	return out

static func lit_glass(castle: CastleTheme) -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("2a2c40")
	glass.emission_enabled = true
	glass.emission = castle.flame
	glass.emission_energy_multiplier = LIT
	return glass

static func _part(mesh: Mesh, paint: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = paint
	return node

## Direğiyle birlikte büyük kulenin tepesindeki armalı flama.
func _flag(foot: Vector3) -> Node3D:
	var pen := LowPoly.new()
	pen.lathe(PackedVector2Array([Vector2(0.0009, 0.0), Vector2(0.0009, -0.034)]), 4, CastleModelMesh.WOOD)
	var pole := _part(pen.commit(), LowPoly.paint())
	pole.position = foot
	var flag := _part(TowerMesh.flag(), CastleSkyline.bunting(theme))
	flag.scale = Vector3.ONE * FLAG
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pole.add_child(flag)
	return pole

## Boyalı kurşun figür: altında yuvarlak altlığı, şatonun ilk engeli.
func _guard() -> Node3D:
	var pen := LowPoly.new()
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.021, 12), 0.0, 0.004, CastleModelMesh.WOOD.darkened(0.2))
	pen.slab(LowPoly.disc(Vector2.ZERO, 0.018, 12), 0.004, 0.006, theme.cloth)
	var stand := _part(pen.commit(), LowPoly.paint())
	stand.position = Vector3(GUARD_AT.x, CastleModelMesh.LAND, GUARD_AT.y)
	var source: Node3D = (load(GUARDS[theme.id][0]) as PackedScene).instantiate()
	var body := Node3D.new()
	var bounds := AABB()
	for part: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = part.mesh
		copy.transform = _place_in(source, part)
		body.add_child(copy)
		var box := copy.transform * part.mesh.get_aabb()
		bounds = bounds.merge(box) if bounds.has_volume() else box
	source.free()
	var size: float = float(GUARDS[theme.id][1]) / bounds.size.y
	var middle := bounds.get_center()
	body.scale = Vector3.ONE * size
	body.position = Vector3(-middle.x, -bounds.position.y, -middle.z) * size + Vector3.UP * 0.006
	stand.add_child(body)
	stand.rotation.y = -0.35
	return stand

static func _place_in(root: Node3D, node: Node3D) -> Transform3D:
	var out := Transform3D.IDENTITY
	var step := node
	while step and step != root:
		out = step.transform * out
		step = step.get_parent() as Node3D
	return out

static func _coin_mesh() -> Mesh:
	return Particles.keep([&"castle model coins"], func() -> Mesh:
		var pen := LowPoly.new()
		var stacks: Array[Vector3] = [Vector3(0.0, 5, 0.0), Vector3(0.019, 3, 0.004), Vector3(-0.012, 2, 0.015)]
		for stack in stacks:
			for i in roundi(stack.y):
				var spot := Vector2(stack.x, stack.z) + Vector2(sin(i * 2.4 + stack.x * 90.0), cos(i * 1.7)) * 0.0010
				pen.slab(LowPoly.disc(spot, 0.0085, 9), i * 0.0034, i * 0.0034 + 0.0030, Color("ffc940").darkened(0.08 * (i % 2)))
		return pen.commit())

## Pirinç asma kilit; dibi y = 0'dadır.
static func _lock_mesh() -> Mesh:
	return Particles.keep([&"castle model lock"], func() -> Mesh:
		var pen := LowPoly.new()
		pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, 0.026, 0.0))
		pen.slab(PackedVector2Array([Vector2(-0.030, -0.020), Vector2(-0.024, -0.026), Vector2(0.024, -0.026), Vector2(0.030, -0.020), Vector2(0.030, 0.020), Vector2(0.024, 0.026), Vector2(-0.024, 0.026), Vector2(-0.030, 0.020)]), -0.009, 0.009, Color("e0a93a"))
		pen.slab(LowPoly.disc(Vector2(0.0, -0.004), 0.0065, 8), 0.008, 0.0105, Color("3a2a1c"))
		pen.slab(PackedVector2Array([Vector2(-0.003, -0.004), Vector2(0.003, -0.004), Vector2(0.005, 0.014), Vector2(-0.005, 0.014)]), 0.008, 0.0105, Color("3a2a1c"))
		pen.place = Transform3D.IDENTITY
		var before := Vector3(-0.018, 0.046, 0.0)
		for i in 7:
			var turn := PI - PI * i / 6.0
			var here := Vector3(cos(turn) * 0.018, 0.062 + sin(turn) * 0.018, 0.0)
			MillMesh.beam(pen, before, here, 0.0075, LowPoly.IRON.lightened(0.35))
			before = here
		MillMesh.beam(pen, before, Vector3(0.018, 0.046, 0.0), 0.0075, LowPoly.IRON.lightened(0.35))
		return pen.commit())

## Örtü bir yanından kalkıp savrulur; altındaki şato o anda ortaya çıkar.
func _sweep() -> void:
	_cover.show()
	var way := create_tween().set_parallel()
	way.tween_property(_cover, "position", Vector3(-0.22, 0.30, -0.10), SWEEP).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	way.tween_property(_cover, "rotation", Vector3(-0.5, 0.9, 1.5), SWEEP)
	way.tween_property(_cover, "scale", Vector3.ONE * 0.05, SWEEP).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	way.chain().tween_callback(func() -> void:
		_cover.hide()
		_cover.transform = Transform3D.IDENTITY)
	Particles.puff(self, global_position + Vector3.UP * 0.08, 8, 0.16, WorldEffects.DUST, 0.35, Vector3.UP, 85.0, 0.3)
