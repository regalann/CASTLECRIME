class_name YardWalls
extends Node3D
## Avluya bakan duvarlar: düz duvarların kimine sarmaşık tırmanır, pencerelerin altına çiçek kutusu asılır. Seranın ve kış
## bahçesinin içine de sarmaşık girer: alt duvara tırmanır, üst duvardan sarkar.
## Çiçek ve yaprak şatonunkidir; karlı şatoda sarmaşık yoktur. Çarpışmaları yoktur, tırmanılmazlar.

const IVY := 0.42             # düz duvarların ne kadarında
const IVY_INSIDE := 0.95      # serada
const KINDS := 3
const IVY_SIZE := Vector2(0.85, 1.1)
const ROSE := 0.045           # yaprakların ne kadarı yerine çiçek
## Kutunun üstünün duvarın dibinden yüksekliği (m), pencerenin modeline göre.
const SILLS: Dictionary[StringName, float] = {
	&"wall_window_open": 1.06, &"wall_window_closed": 1.06, &"wall_archedwindow_open": 0.80, &"wall_archedwindow_gated": 0.80,
}
const BOX := Vector3(1.70, 0.22, 0.25)   # m
const BOX_FROM := 0.35        # m, duvarın ortasından kutunun arkasına
const BLOOMS := 7
const SEED := 29

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = SEED + layout.rooms.size()
	if not theme.cold:
		var patches := ivy_spots(layout, theme, random)
		for kind in KINDS:
			var spots: Array[Transform3D] = []
			for i in range(kind, patches.size(), KINDS):
				spots.append(patches[i])
			for patch in LowPoly.many_by_room(layout, ivy(theme, SEED + kind), spots):
				add_child(patch)
	var boxes := box_spots(layout)
	for row in LowPoly.many_by_room(layout, _box(theme), boxes):
		add_child(row)
	var blooms: Array[Transform3D] = []
	for at in boxes:
		for i in BLOOMS:
			var x := ((i + 0.5) / BLOOMS - 0.5) * (BOX.x - 0.16) + random.randf_range(-0.05, 0.05)
			blooms.append(at * Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * random.randf_range(0.62, 0.95)), Vector3(x, -0.02, random.randf_range(-0.05, 0.05))))
	for row in LowPoly.many_by_room(layout, MeadowMesh.bloom(theme.bloom), blooms, YardMeadow.paint(theme), theme.petals):
		add_child(row)

# ---- Plan ---------------------------------------------------------------------------

static func _over_yard(layout: LevelLayout, face: CastleWalls.Face) -> bool:
	var below := layout.occupant(0, face.cell.x, face.cell.y)
	return CastleWalls.is_outdoors(face.front) and below != null and below.open_sky

## Kutuların yeri: üstünün ortası, +Z'si avluya.
static func box_spots(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var taken := WallHangings.kept_clear(layout)
	for face in CastleWalls.faces(layout):
		if not SILLS.has(face.model) or not _over_yard(layout, face):
			continue
		var at := face.at.translated_local(Vector3(0, SILLS[face.model], BOX_FROM + BOX.z / 2.0))
		var reach := at * AABB(Vector3(-BOX.x / 2.0, -BOX.y, -BOX.z / 2.0), BOX + Vector3(0, 0.3, 0))
		if not taken.any(func(box: AABB) -> bool: return box.intersects(reach)):
			out.append(at)
	return out

## Sarmaşığın dibi, duvarın dibinin ortası. Flamanın, afişin ve duvara dayalı eşyanın duvarı boş kalır.
static func ivy_spots(layout: LevelLayout, theme: CastleTheme, random: RandomNumberGenerator) -> Array[Transform3D]:
	var busy: Array[Vector3] = []
	for flag in WallHangings.banner_spots(layout, LevelKit.bounds(StringName("props/%s" % theme.banner))):
		busy.append(flag.origin)
	for row in WantedPosters.places(layout, theme):
		for poster: Transform3D in row:
			busy.append(poster.origin)
	for row: Array in WallPegs.places(layout, theme).values():
		for peg: Transform3D in row:
			busy.append(peg.origin)
	for at in Murals.places(layout, theme):
		busy.append(at.origin)
	busy.append(MouseHouse.place(layout, theme.id).origin)
	var taken := WallHangings.kept_clear(layout)
	var out: Array[Transform3D] = []
	for face in CastleWalls.faces(layout):
		var inside := face.front != null and RoomSets.has_ivy(face.front, theme)
		if face.model != &"wall" or (not inside and (face.key.x != 0 or not _over_yard(layout, face))) or random.randf() > (IVY_INSIDE if inside else IVY):
			continue
		var near := face.at.origin
		if busy.any(func(other: Vector3) -> bool: return Vector2(other.x - near.x, other.z - near.z).length() < 2.2 and absf(other.y - near.y) < LevelLayout.STOREY - 0.5):
			continue
		var reach := face.at * AABB(Vector3(-1.5, 0.1, 0.3), Vector3(3.0, 3.0, 0.5))
		if taken.any(func(box: AABB) -> bool: return box.intersects(reach)):
			continue
		var hung := Transform3D(Basis(Vector3.BACK, PI), Vector3.UP * LevelLayout.STOREY) if face.key.x > 0 else Transform3D.IDENTITY
		out.append(face.at * hung * Transform3D(Basis.from_scale(Vector3(random.randf_range(IVY_SIZE.x, IVY_SIZE.y), random.randf_range(IVY_SIZE.x, 1.0), 1.0)), Vector3.ZERO))
	return out

# ---- Mesh ---------------------------------------------------------------------------

## Duvarın yüzü bu yükseklikte ortasından ne kadar ötede: altta ve üstte koyu taş kuşak vardır.
static func _wall_face(y: float) -> float:
	if y < 0.62:
		return lerpf(0.52, 0.34, smoothstep(0.46, 0.62, y))
	return lerpf(0.34, 0.52, smoothstep(3.0, 3.2, y))

## Birkaç dal kıvrıla kıvrıla tırmanır, iki yanından yaprak verir; dibinde sık, tepesinde seyrek.
static func ivy(theme: CastleTheme, kind: int) -> ArrayMesh:
	var pen := LowPoly.new()
	var random := RandomNumberGenerator.new()
	random.seed = kind
	var leaf := theme.grass.darkened(0.12)
	var bark := Color("5a4632").lerp(leaf, 0.2)
	for stem in 9:
		var at := Vector2(random.randf_range(-1.15, 1.15), 0.02)
		var lean := random.randf_range(-0.45, 0.45)
		var top := random.randf_range(1.2, 3.35)
		var step := 0
		while at.y < top and absf(at.x) < 1.75:
			lean = clampf(lean + random.randf_range(-0.35, 0.35), -0.9, 0.9)
			var next := at + Vector2(sin(lean), cos(lean)) * 0.13
			_twig(pen, at, next, lerpf(0.030, 0.012, at.y / 3.4), bark)
			for side: float in [-1.0, 1.0]:
				if random.randf() < lerpf(1.0, 0.72, at.y / 3.4):
					var spot := next + Vector2(cos(lean), -sin(lean)) * side * random.randf_range(0.05, 0.17)
					var size := lerpf(0.155, 0.095, at.y / 3.4) * random.randf_range(0.8, 1.2)
					if random.randf() < ROSE:
						_rose(pen, spot, size * 0.62, theme.petals[step % theme.petals.size()], theme.thread)
					else:
						_leaf(pen, spot, size, lean * 0.5 - side * random.randf_range(0.5, 1.3), leaf.lightened(random.randf_range(0.0, 0.20)).darkened(random.randf_range(0.0, 0.22)))
			at = next
			step += 1
	return pen.commit()

static func _twig(pen: LowPoly, from: Vector2, to: Vector2, wide: float, color: Color) -> void:
	var side := (to - from).normalized().orthogonal() * wide / 2.0
	var a := Vector3(from.x - side.x, from.y - side.y, _wall_face(from.y))
	var b := Vector3(from.x + side.x, from.y + side.y, _wall_face(from.y))
	var c := Vector3(to.x + side.x, to.y + side.y, _wall_face(to.y))
	var d := Vector3(to.x - side.x, to.y - side.y, _wall_face(to.y))
	pen.triangle(a, c, b, color)
	pen.triangle(a, d, c, color)

## Ortasından kırık, ucu aşağı bakan yaprak: iki yarısı ayrı ışık alır.
static func _leaf(pen: LowPoly, at: Vector2, size: float, turn: float, color: Color) -> void:
	var z := _wall_face(at.y) + 0.02
	var points: Array[Vector2] = [Vector2(0, 0.45), Vector2(0.62, 0.30), Vector2(0.42, -0.25), Vector2(0, -0.85), Vector2(-0.42, -0.25), Vector2(-0.62, 0.30)]
	var out: Array[Vector3] = []
	for i in points.size():
		var p := points[i].rotated(turn) * size
		out.append(Vector3(at.x + p.x, at.y + p.y, z + (0.055 if i in [0, 3] else 0.012)))
	pen.triangle(out[0], out[1], out[2], color)
	pen.triangle(out[0], out[2], out[3], color)
	pen.triangle(out[0], out[3], out[4], color.darkened(0.12))
	pen.triangle(out[0], out[4], out[5], color.darkened(0.12))

static func _rose(pen: LowPoly, at: Vector2, size: float, petal: Color, heart: Color) -> void:
	var z := _wall_face(at.y) + 0.05
	var middle := Vector3(at.x, at.y, z + 0.035)
	for i in 5:
		var a := Vector2.RIGHT.rotated(TAU * i / 5.0) * size
		var b := Vector2.RIGHT.rotated(TAU * (i + 1) / 5.0) * size
		pen.triangle(middle, Vector3(at.x + b.x, at.y + b.y, z), Vector3(at.x + a.x, at.y + a.y, z), petal.darkened(0.10 * (i % 2)))
	pen.ball(middle, size * 0.28, 5, heart)

## Tahta kutu; başlangıcı üstünün ortası.
static func _box(theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var wood := WallPegsMesh.WOOD
	var half := BOX / 2.0
	var outer := PackedVector2Array([Vector2(-half.x, -half.z), Vector2(half.x, -half.z), Vector2(half.x, half.z), Vector2(-half.x, half.z)])
	pen.slab(outer, -BOX.y, -0.030, wood)
	pen.strip(Vector2(-half.x + 0.03, 0), Vector2(half.x - 0.03, 0), BOX.z - 0.05, -0.030, -0.024, Color("3d2c20"))
	for z: float in [-half.z, half.z]:
		pen.strip(Vector2(-half.x - 0.02, z), Vector2(half.x + 0.02, z), 0.035, -0.055, 0.0, wood.lightened(0.10))
	for x: float in [-half.x, half.x]:
		pen.strip(Vector2(x, -half.z), Vector2(x, half.z), 0.035, -0.055, 0.0, wood.lightened(0.10))
	for x: float in [-half.x * 0.72, half.x * 0.72]:
		pen.strip(Vector2(x, -half.z), Vector2(x, half.z - 0.04), 0.07, -BOX.y - 0.05, -BOX.y, WallPegsMesh.DARK)
	# Önüne şatonun renginde bir çizgi.
	pen.strip(Vector2(-half.x + 0.06, half.z + 0.003), Vector2(half.x - 0.06, half.z + 0.003), 0.008, -0.155, -0.115, WallPegsMesh.soft(theme.cloth))
	return pen.commit()
