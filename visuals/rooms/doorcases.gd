class_name Doorcases
extends Node3D
## Kapıların çerçevesi her şatoda ayrıdır: kedi şatosunda tırmalama direkleri ve uyuyan tekir, simyacıda kitap kuleleri ve
## açık büyü kitabı, buzda kardan çıkan penguen... Kapının iki yüzüne birer tane konur: iki direk ve kornişe yaslanan alınlık.
## Hangisi olduğu temada yazar (`CastleTheme.door`), modelleri assets/_build/doorcases.py çizer. Çarpışmaları yoktur.
## Kilitli kapıların kendi girişi vardır, onlara konmaz.

const E := LevelLayout.Edge
const FACE := 0.25                     # m, duvarın ortasından yüzüne
const SEEN := 60.0                     # m
## Direklerin ve alınlığın kapladığı yer; +Z odadır. Mobilyanın ya da lambanın durduğu yere çerçeve konmaz.
const POSTS: Dictionary[LevelLayout.Edge, float] = { E.DOOR: 1.275, E.WIDE: 1.875 }
const POST := AABB(Vector3(-0.12, 0.30, 0.0), Vector3(0.24, 2.90, 0.20))
const CROWN := AABB(Vector3(-0.95, 3.16, 0.0), Vector3(1.90, 0.40, 0.45))
## Alınlığın önü: tavandan, ipten sarkan buraya gelirse onu örter.
const VIEW := AABB(Vector3(-0.95, 2.90, 0.0), Vector3(1.90, 0.70, 1.30))
## İki kanatlı geçidin duvarı ve köşelerindeki çapraz destekler: destekler kapalı kanadın içinden geçerdi.
const SCAFFOLD := &"structure/wall_open_scaffold"
const BRACE := AABB(Vector3(-1.80, 2.20, -0.11), Vector3(3.60, 1.10, 0.22))

## Kapıları giydirilecek şato.
var castle: Node3D

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_drop_braces()
	if theme.door == &"":
		return
	var skin: Material
	for edge in POSTS:
		var mesh := LowPoly.model(part(theme, edge))
		if skin == null:
			skin = Railings.paint(theme, mesh)
		for spot in places(layout, edge):
			var one := MeshInstance3D.new()
			one.mesh = mesh
			one.material_override = skin
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # duvara yapışıktır
			one.visibility_range_end = SEEN
			one.transform = spot
			add_child(one)

static func part(theme: CastleTheme, edge: LevelLayout.Edge) -> StringName:
	return StringName("decor/doorcase_%s%s" % [theme.door, DoorLeaf.WIDE if edge == E.WIDE else ""])

## Çerçevelerin yeri: kapının iki yüzü, +Z'si odaya bakar.
static func places(layout: LevelLayout, edge: LevelLayout.Edge) -> Array[Transform3D]:
	var taken: Array[AABB] = []
	for p in layout.pieces:
		taken.append(p.box())
	var swings: Dictionary[LevelLayout.Opening, Array] = {}
	for o in layout.openings:
		swings[o] = DoorLeaf.swing(o)
	var out: Array[Transform3D] = []
	for o in layout.openings:
		if o.edge != edge or o.lock != &"":
			continue
		var full := taken.duplicate()
		for other in layout.openings:
			if other != o:
				full.append_array(swings[other])   # köşedeki öbür kapının açılan kanadı
		for turn: float in [0.0, PI]:
			var spot := Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw) + turn), o.pos).translated_local(Vector3.BACK * FACE)
			if not boxes(spot, edge).any(func(box: AABB) -> bool: return full.any(box.intersects)):
				out.append(spot)
	return out

static func boxes(spot: Transform3D, edge: LevelLayout.Edge) -> Array[AABB]:
	return [spot * CROWN, spot.translated_local(Vector3(POSTS[edge], 0, 0)) * POST, spot.translated_local(Vector3(-POSTS[edge], 0, 0)) * POST]

static func posts(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for edge in POSTS:
		for spot in places(layout, edge):
			out.append_array(boxes(spot, edge).slice(1))
	return out

## Başka bir süsün önüne gelmeyeceği alınlıklar.
static func views(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for edge in POSTS:
		for spot in places(layout, edge):
			out.append(spot * VIEW)
	return out

func _drop_braces() -> void:
	var bare: ArrayMesh
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		if PieceLooks.name_of(piece) != SCAFFOLD:
			continue
		for wall: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			if bare == null:
				bare = without(wall.mesh, BRACE)
			wall.mesh = bare

## Modelin, köşelerinin üçü de kutunun içinde kalan üçgenleri atılmış hâli.
static func without(mesh: Mesh, box: AABB) -> ArrayMesh:
	var out := ArrayMesh.new()
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var old: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var kept := PackedInt32Array()
		for i in range(0, old.size(), 3):
			if not (box.has_point(at[old[i]]) and box.has_point(at[old[i + 1]]) and box.has_point(at[old[i + 2]])):
				kept.append_array(old.slice(i, i + 3))
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		out.surface_set_material(surface, mesh.surface_get_material(surface))
	return out
