class_name NightLife
extends Node3D
## Gecenin canlıları: büyük kulenin çevresinde uçanlar, avluda ateş böcekleri, meşalelerde pervaneler, karanlıkta göz
## kırpan gözler. Hepsi gölgelendiricide kımıldar; yalnızca görüntüdür, engel olan canlılarla ilgisi yoktur.

const F := CastleTheme.Flyer
## Türe göre: kaç tane, boyunun katı, kulenin tepesinden yüksekliği ve uzaklığı (m, en az ve en çok), tur/sn, kanat
## çırpışı, süzülmesi, titrekliği (m), kanadının eklemi.
const FLOCKS: Dictionary[CastleTheme.Flyer, Dictionary] = {
	F.BAT: { "count": 11, "size": 1.7, "height": Vector2(-4.0, 6.0), "radius": Vector2(5.5, 14.0), "speed": Vector2(0.045, 0.10), "flap": 17.0, "glide": 0.0, "jitter": 1.1, "elbow": 0.30 },
	F.GULL: { "count": 8, "size": 1.6, "height": Vector2(1.0, 9.0), "radius": Vector2(9.0, 24.0), "speed": Vector2(0.018, 0.035), "flap": 6.0, "glide": 0.9, "jitter": 0.5, "elbow": 0.34 },
	F.GOOSE: { "count": 7, "size": 1.5, "height": Vector2(7.0, 7.0), "radius": Vector2(30.0, 30.0), "speed": Vector2(0.022, 0.022), "flap": 7.0, "glide": 0.0, "jitter": 0.0, "elbow": 0.40 },
	F.DRAKE: { "count": 4, "size": 1.5, "height": Vector2(1.0, 8.0), "radius": Vector2(8.0, 18.0), "speed": Vector2(0.03, 0.05), "flap": 7.5, "glide": 0.6, "jitter": 0.6, "elbow": 0.63 },
	F.BALLOON: { "count": 20, "size": 1.4, "height": Vector2(-9.0, -9.0), "radius": Vector2(7.0, 26.0), "speed": Vector2(0.002, 0.004), "flap": 0.0, "glide": 0.0, "jitter": 0.0, "elbow": 0.0 },
}
const RISE := 30.0             # m, balonun damdan kaybolduğu yere kadar yükselişi
const WIDEST := 60.0           # m, uçanların kuleden en çok uzaklaştığı yer
const TWINKLES := 1.0 / 9.0    # m² başına ateş böceği
const MOTHS := 3               # meşale başına
const EYES := 8                # hayvan, en çok
const EYES_APART := 5.0        # m

var _eyes: ShaderMaterial

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	if theme.flyer != F.NONE:
		_fly(roost(layout), theme, random)
	if theme.fireflies.a > 0.0:
		_twinkle(fireflies(layout, random), theme.fireflies, random)
	if theme.weather in [CastleTheme.Weather.CLEAR, CastleTheme.Weather.MIST]:
		_moths(layout, random)
	_peep(eyes(layout, random), theme, random)

## Gözler biri yaklaşınca siner.
func _process(_delta: float) -> void:
	if _eyes:
		_eyes.set_shader_parameter(&"feet", YardMeadow.feet(get_tree()))

func _fly(centre: Vector3, theme: CastleTheme, random: RandomNumberGenerator) -> void:
	var flock := FLOCKS[theme.flyer]
	var node := FlyerMesh.swarm(self, FlyerMesh.build(theme.flyer, theme.flyer_color), flock.count)
	for i: int in flock.count:
		var radius := random.randf_range(flock.radius.x, flock.radius.y)
		var speed := random.randf_range(flock.speed.x, flock.speed.y) * (-1.0 if i % 3 == 2 else 1.0)
		var phase := random.randf()
		var height := random.randf_range(flock.height.x, flock.height.y)
		if theme.flyer == F.GOOSE:
			# V biçiminde, hepsi aynı yöne
			var row := (i + 1) / 2
			radius += row * 1.7 * (1.0 if i % 2 == 0 else -1.0)
			phase = 1.0 - row * 0.011
			speed = flock.speed.x
		node.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, centre))
		node.multimesh.set_instance_custom_data(i, Color(radius, speed, phase, height))
		node.multimesh.set_instance_color(i, theme.petals[i % theme.petals.size()] if theme.flyer == F.BALLOON else Color.WHITE)
	node.material_override = FlyerMesh.wings(flock.size, flock.flap, flock.glide, flock.jitter, RISE if theme.flyer == F.BALLOON else 0.0, flock.elbow)
	node.custom_aabb = AABB(centre - Vector3(WIDEST, 25.0, WIDEST), Vector3(WIDEST * 2.0, 60.0, WIDEST * 2.0))

func _moths(layout: LevelLayout, random: RandomNumberGenerator) -> void:
	var flames: Array[Vector3] = []
	for p in layout.points:
		if p.kind == LevelMarker.Kind.LIGHT and p.tag in [&"torch", &"lantern"] and layout.room_by_id(p.room).open_sky:
			flames.append(p.pos + Vector3.UP * 0.2)
	if flames.is_empty():
		return
	var node := FlyerMesh.swarm(self, FlyerMesh.moth(), flames.size() * MOTHS)
	for i in flames.size() * MOTHS:
		node.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, flames[i / MOTHS]))
		node.multimesh.set_instance_custom_data(i, Color(random.randf_range(0.22, 0.45), random.randf_range(0.7, 1.3) * (1.0 if i % 2 == 0 else -1.0), random.randf(), random.randf_range(-0.1, 0.35)))
		node.multimesh.set_instance_color(i, Color.WHITE)
	node.material_override = FlyerMesh.wings(1.5, 34.0, 0.0, 0.16, 0.0)
	node.visibility_range_end = 26.0

func _peep(spots: Array[Vector3], theme: CastleTheme, random: RandomNumberGenerator) -> void:
	_eyes = ShaderMaterial.new()
	_eyes.shader = preload("peeper.gdshader")
	_eyes.set_shader_parameter(&"tint", theme.eyes)
	_eyes.set_shader_parameter(&"eye_level", PeeperMesh.eye_level(theme.peeper))
	# Baykuş başını herkesten çok çevirir.
	_eyes.set_shader_parameter(&"tilt", 0.55 if theme.peeper == CastleTheme.Peeper.OWL else 0.16)
	_scatter(PeeperMesh.build(theme.peeper, theme.weather == CastleTheme.Weather.SNOW), _eyes, spots, random)

func _twinkle(spots: Array[Vector3], color: Color, random: RandomNumberGenerator) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.16
	var paint := ShaderMaterial.new()
	paint.shader = preload("fireflies.gdshader")
	paint.set_shader_parameter(&"tint", color)
	_scatter(quad, paint, spots, random)

func _scatter(mesh: Mesh, paint: Material, spots: Array[Vector3], random: RandomNumberGenerator) -> void:
	var node := FlyerMesh.swarm(self, mesh, spots.size())
	for i in spots.size():
		node.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
		node.multimesh.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), 0.0))
		node.multimesh.set_instance_color(i, Color.WHITE)
	node.material_override = paint

# ---- Plan -------------------------------------------------------------------------

## Uçanların çevresinde döndüğü yer: büyük kulenin tepesi, kule yoksa avlunun üstü.
static func roost(layout: LevelLayout) -> Vector3:
	for tower in CastleSkyline.towers(layout):
		if tower.kind == CastleSkyline.Kind.KEEP:
			return tower.at + Vector3.UP * 10.0
	var yards := YardMeadow.yards(layout)
	var middle := yards[0].rect.get_center() if not yards.is_empty() else Vector2.ZERO
	return Vector3(middle.x, 16.0, middle.y)

static func fireflies(layout: LevelLayout, random: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for yard in YardMeadow.yards(layout):
		for i in int(yard.rect.get_area() * TWINKLES):
			var at := yard.rect.position + yard.rect.size * Vector2(random.randf_range(0.05, 0.95), random.randf_range(0.12, 0.88))
			out.append(Vector3(at.x, random.randf_range(0.5, 2.6), at.y))
	return out

## Altında, aynı ya da alt katta, gökyüzü açık bir yer var mı? Oradan bakan, pencerenin önünde havada duranı görürdü.
static func is_over_yard(layout: LevelLayout, at: Vector3) -> bool:
	for level in range(floori(at.y / LevelLayout.STOREY), -3, -1):
		var below := layout.occupant(level, floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))
		if below and below.open_sky:
			return true
	return false

## Avlunun dış pencerelerinin eşiğinden ve çalıların tepesinden bakanların yeri.
static func eyes(layout: LevelLayout, random: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for face in CastleWalls.faces(layout):
		if face.back == null and face.front and face.front.open_sky and MoonShafts.OPENINGS.has(face.model):
			var opening: Rect2 = MoonShafts.OPENINGS[face.model]
			var at := face.at * Vector3(random.randf_range(0.3, 0.7) * opening.size.x + opening.position.x, opening.position.y + 0.18, -0.85)
			if not is_over_yard(layout, at):
				out.append(at)
	for p in layout.pieces:
		if "hedge" in String(p.model) and layout.room_by_id(p.room).open_sky:
			var box := p.box()
			out.append(box.get_center() + Vector3(0.0, box.size.y / 2.0 + 0.10, 0.0))
	for i in range(out.size() - 1, -1, -1):
		if out.slice(0, i).any(func(other: Vector3) -> bool: return other.distance_to(out[i]) < EYES_APART):
			out.remove_at(i)
	while out.size() > EYES:
		out.remove_at(random.randi() % out.size())
	return out
