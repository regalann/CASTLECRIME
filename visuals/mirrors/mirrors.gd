class_name Mirrors
extends Node3D
## Oyuncuların kendini gördüğü aynalar: üste kocaman ekip aynası, her şatoda birkaç odada şatosuna yakışan birer boy
## aynası. Duvara yaslanırlar, çarpışmaları yoktur. Yerlerini plandan bulurlar: önü boş duvar, olursa kapının tam karşısı
## ki odaya giren bir hırsızla burun buruna gelsin. Şapka askısının ve makyaj odasının camlarını (`mirror_glass`) da
## canlandırır.

## Aynanın yeri.
class Stand:
	var room: LevelLayout.Room
	## Duvarın dibi; +Z'si odaya bakar.
	var wall: Transform3D
	## Aynanın ölçüsü (m).
	var size: Vector3

	func _init(p_room: LevelLayout.Room, p_wall: Transform3D, p_size: Vector3) -> void:
		room = p_room
		wall = p_wall
		size = p_size

	## Boş kalması gereken yer; `ahead` kadar önü de istenirse.
	func box(ahead := 0.0) -> AABB:
		var half := size.x / 2.0 + BESIDE
		return wall * AABB(Vector3(-half, 0.0, BEHIND), Vector3(half * 2.0, size.y + 0.1, FOOT + size.z - BEHIND + ahead))

	## Modelin duruşu: dibi süpürgeliğin önünde, tepesi duvarda.
	func lean(tall: float) -> Transform3D:
		return wall * Transform3D(Basis(Vector3.RIGHT, -asin((FOOT - TOP) / tall)), Vector3(0.0, LevelLayout.FLOOR_TOP, FOOT))

const CREW := &"hideout/mirror_crew"
const GILDED := &"decor/mirror_gilded"
const CARVED := &"decor/mirror_carved"
const FUN := &"decor/mirror_fun"
## Şatonun aynası; yazılmayanınki altın yaldızlıdır.
const FRAMES: Dictionary[StringName, StringName] = {
	&"goose_manor": CARVED, &"pirate_fort": CARVED, &"alchemist_castle": CARVED, &"ice_castle": &"decor/mirror_ice", &"toy_castle": FUN,
}
const TALL := Vector3(1.56, 3.05, 0.35)     # m, boy aynalarının sığdığı ölçü
const HUGE := Vector3(2.62, 3.24, 0.20)
## Lunapark aynaları sırayla: fıçı, sırık, dalga (`MirrorGlass.fit`).
const BENDS: Array[Vector4] = [Vector4(0.56, 1.28, 0.0, 0.0), Vector4(1.70, 0.68, 0.0, 0.0), Vector4(1.05, 0.95, 0.48, 0.10)]
## Duvarın ortasından uzaklıklar (m): aynanın dibi süpürgeliğin önünde, tepesi duvarın taşlarında.
const FOOT := 0.515
const TOP := 0.34
const BEHIND := 0.2
const BESIDE := 0.12          # m, iki yanında kalan boşluk
const STAND_BACK := 1.5       # m, önünde bakana kalan yer
## Üsteki aynanın yeri: değirmenin güney duvarında, köşesinden bu kadar ötede; boy cetvelinin yanı.
const MILL := &"mill"
const CREW_AT := 11.50        # m
## Aynanın yakıştığı odalar, adlarındaki sözcüğe göre; önce yazılan önce alır.
const ROOMS: Array[String] = [
	"bedroom", "entrance", "foyer", "hall", "nave", "gate", "guest", "costumes", "maid", "theatre", "apprentice", "command", "gallery", "study", "corridor",
]
const MOST := 3
const WALLS: Array[StringName] = [&"wall", &"wall_arched"]
const ALONG: Array[float] = [0.0, -0.4, 0.4, -0.8, 0.8, -1.2, 1.2]
const FROM_POST := 2.1        # m, yandaki geniş geçidin ortasından direğinin dışına
const DOOR_SIGHT := 14.0      # m, bundan uzaktaki kapıdan ayna seçilmez
const BEYOND := 6.0           # m, yansıma karşı duvardan bu kadar öteyi de gösterir: açık kapının ardı boş kalmasın
const FARTHEST := 34.0        # m, en uzun salonlarda bile bundan ötesi çizilmez
const STEP := 0.25            # m
const SEEN_THROUGH: Array[LevelLayout.Edge] = [LevelLayout.Edge.OPEN, LevelLayout.Edge.RAIL, LevelLayout.Edge.WIDE, LevelLayout.Edge.BARS]
const BADGE := 0.150          # m, tepedeki madalyondaki arma

var _eye: MirrorEye

## `dressing`: şatonun süsleri; duvara asılı aynalar onların içindedir.
func setup(castle: Level, dressing: Node3D, theme: CastleTheme, air: CastleAir, lights: CastleLights) -> void:
	_eye = MirrorEye.new(air)
	add_child(_eye)
	castle.tree_exiting.connect(_eye.close)
	var at_home := _mill(castle.layout) != null
	if not at_home:
		_eye.darken(theme.sky_top)
	for home: Node3D in [castle, dressing]:
		for part: MeshInstance3D in home.find_children(MirrorGlass.PART + "*", "MeshInstance3D", true, false):
			_eye.add(part, _depth_of(castle, part))
	var bends := 0
	for stand in stands(castle.layout):
		var frame: StringName = CREW if at_home else FRAMES.get(theme.id, GILDED)
		var model := LevelKit.create(frame)
		model.transform = stand.lean(LevelKit.bounds(frame).end.y)
		add_child(model)
		_finish(model, theme, lights)
		var glass := model.find_child(MirrorGlass.PART, true, false) as MeshInstance3D
		var bend := Vector4(1.0, 1.0, 0.0, 0.0)
		if frame == FUN:
			bend = BENDS[bends % BENDS.size()]
			bends += 1
		_eye.add(glass, _depth_of(castle, glass), bend)
		# Bükülen ve yaslanan camın resmi, camın düz ve dik haline göredir; orada kendi çerçevesinin arkası görünmesin.
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			part.layers = MirrorGlass.LAYER

## Madalyona şatonun arması, kollarındaki mumlara alev; ampullü çerçevenin yalnızca ışığı.
func _finish(model: Node3D, theme: CastleTheme, lights: CastleLights) -> void:
	var badge := model.find_child("badge", true, false) as Node3D
	if badge:
		badge.add_child(_emblem(theme.emblem))
	if lights == null:
		return
	var wicks: Array[Vector3] = []
	for wick: Node3D in model.find_children("wick_*", "Node3D", true, false):
		wicks.append(wick.global_position)
	if wicks:
		lights.add_flames(wicks, 0.17)
		var middle: Vector3 = wicks.reduce(func(sum: Vector3, at: Vector3) -> Vector3: return sum + at, Vector3.ZERO) / wicks.size()
		lights.add_lamp(&"candle", Transform3D(model.global_basis, middle + model.global_basis.z * 0.2))
	var bulbs := model.find_child("glow", true, false) as Node3D
	if bulbs:
		lights.add_lamp(&"candle", Transform3D(model.global_basis, bulbs.global_position))

static func _emblem(emblem: StringName) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = Particles.keep([&"mirror badge"], func() -> Resource:
		var sheet := QuadMesh.new()
		sheet.size = Vector2.ONE * BADGE
		return sheet)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.material_override = Particles.keep([&"mirror badge", emblem], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://visuals/materials/emblems/%s.svg" % emblem)
		m.albedo_color = TreasuryMesh.GOLD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 0.35
		return m)
	return node

static func _depth_of(castle: Level, part: Node3D) -> float:
	return depth(castle.layout, castle.global_transform.affine_inverse() * part.global_transform)

## Yansımanın uzanacağı yer (m): camdan bakınca görünen en uzak duvara, biraz da ötesine. Korkuluğun ve geniş geçidin
## ardı da görünür; kapı kapalı sayılır.
static func depth(layout: LevelLayout, place: Transform3D) -> float:
	var level := floori(place.origin.y / LevelLayout.STOREY)
	var normal := place.basis.z.normalized()
	var most := 0.0
	for turn in range(-45, 46, 15):
		var way := normal.rotated(Vector3.UP, deg_to_rad(turn)) * STEP
		var at := place.origin
		var cell := _cell(at)
		while (at - place.origin).dot(normal) < FARTHEST:
			var next := _cell(at + way)
			if next != cell and _blocked(layout, level, cell, next):
				break
			cell = next
			at += way
		most = maxf(most, (at - place.origin).dot(normal))
	return minf(most + BEYOND, FARTHEST)

static func _cell(at: Vector3) -> Vector2i:
	return Vector2i(floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))

## Komşu iki karenin arası görünmüyor mu; köşeden geçilmez.
static func _blocked(layout: LevelLayout, level: int, from: Vector2i, to: Vector2i) -> bool:
	if absi(from.x - to.x) + absi(from.y - to.y) != 1 or not layout.occupant(level, to.x, to.y):
		return true
	var key := Vector4i(level, 0, maxi(from.y, to.y), from.x) if from.x == to.x else Vector4i(level, 1, maxi(from.x, to.x), from.y)
	return layout.edges.has(key) and layout.edges[key] not in SEEN_THROUGH

# --- Yerler ---

## Aynaların yerleri. Duvara başka bir şey asan ve dibine bir şey döken bunları boş bırakır (`WallHangings.kept_clear`,
## `FloorRugs.taken`).
static func stands(layout: LevelLayout) -> Array[Stand]:
	if not layout.has_meta(&"mirrors"):
		var mill := _mill(layout)
		layout.set_meta(&"mirrors", _beside_the_ruler(mill) if mill else _best_rooms(layout))
	return layout.get_meta(&"mirrors")

## Üssün değirmeni; şatolarda yoktur.
static func _mill(layout: LevelLayout) -> LevelLayout.Room:
	for room in layout.rooms:
		if room.id == MILL:
			return room
	return null

static func _beside_the_ruler(mill: LevelLayout.Room) -> Array[Stand]:
	var foot := Vector3(mill.rect.position.x + CREW_AT, mill.floor_y(), mill.rect.end.y)
	return [Stand.new(mill, Transform3D(Basis(Vector3.UP, PI), foot), HUGE)]

static func _best_rooms(layout: LevelLayout) -> Array[Stand]:
	var out: Array[Stand] = []
	var walls := CastleWalls.faces(layout)
	var taken := WallHangings.in_use(layout)
	for word in ROOMS:
		for room in layout.rooms:
			if out.size() < MOST and word in String(room.id).split("_") and not room.open_sky:
				var best := _best_wall(layout, room, walls, taken)
				if best:
					out.append(best)
					break
	return out

## Odada aynanın sığdığı yerlerin en iyisi; yoksa null.
static func _best_wall(layout: LevelLayout, room: LevelLayout.Room, walls: Array[CastleWalls.Face], taken: Array[AABB]) -> Stand:
	var best: Stand = null
	var most := -INF
	var solid := layout.wall_boxes(room.id)
	var floors := FloorRugs.in_use(layout, room)
	for face in walls:
		if face.front != room or face.key.x != room.level or face.model not in WALLS:
			continue
		for x in ALONG:
			var stand := Stand.new(room, face.at.translated_local(Vector3(x, 0.0, 0.0)), TALL)
			var ahead := stand.box(STAND_BACK)
			var flat := Rect2(ahead.position.x, ahead.position.z, ahead.size.x, ahead.size.z)
			var foot := stand.wall * AABB(Vector3(-TALL.x / 2.0, 0.1, LevelLayout.WALL + 0.01), Vector3(TALL.x, 0.1, 0.1))
			if taken.any(ahead.intersects) or solid.any(foot.intersects) or floors.any(flat.intersects) or not FloorRugs.is_floor(layout, room, flat) or _at_a_post(layout, stand.wall):
				continue
			var worth := _greeting(layout, room, stand.wall) - absf(x) * 0.1
			if worth > most:
				most = worth
				best = stand
	return best

## Aynı duvardaki geniş geçidin direğine dayanıyor mu.
static func _at_a_post(layout: LevelLayout, wall: Transform3D) -> bool:
	for o in layout.openings:
		var middle := wall.affine_inverse() * o.pos
		if o.edge == LevelLayout.Edge.WIDE and absf(middle.y) < 1.0 and absf(middle.z) < 0.6 and absf(middle.x) < TALL.x / 2.0 + FROM_POST:
			return true
	return false

## Odaya girene kendini ne kadar gösterdiği: yakındaki kapının tam karşısında 0'a yakındır, kaçık durdukça azalır.
static func _greeting(layout: LevelLayout, room: LevelLayout.Room, wall: Transform3D) -> float:
	var best := -DOOR_SIGHT
	for o in layout.openings:
		if room.id not in [o.a, o.b] or o.edge not in [LevelLayout.Edge.DOOR, LevelLayout.Edge.WIDE]:
			continue
		var door := wall.affine_inverse() * o.pos
		if absf(door.y) < 1.0 and door.z > 2.0 and door.z < DOOR_SIGHT:
			best = maxf(best, -absf(door.x) - door.z * 0.1)
	return best
