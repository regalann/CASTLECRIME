class_name VoiceDoorBack
extends MeshInstance3D
## Konuşan kapının yüzü olmayan yanı. Modelde düz bir levhadır; üstüne tahtalar, demir kuşaklar ve birinin tebeşirle
## çizdiği karikatürü konur. Kapının kanadına takılır, onunla açılır.

const LEAF := "voice_door_leaf"
const BACK := -0.125        # m, kanadın arka yüzü
const PLANK := 0.32         # m
const GAP := 0.012
const THICK := 0.035
const STRAPS: Array[float] = [0.55, 2.35]     # m, kuşakların yüksekliği
const DOODLE := preload("door_doodle.svg")
const DOODLE_SIZE := 1.25   # m
const DOODLE_AT := 1.45     # m, ortasının yerden yüksekliği

static func fit(leaf: MeshInstance3D, wood: Color) -> VoiceDoorBack:
	for child in leaf.get_children():
		if child is VoiceDoorBack:
			return child
	var back := VoiceDoorBack.new()
	var outline := _outline(leaf.mesh)
	back.mesh = _planks(outline, Color("8a5a3a") * wood)
	back.material_override = Particles.keep([&"plank"], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		return m)
	leaf.add_child(back)
	var box := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		box = box.expand(point)
	var chalk := MeshInstance3D.new()
	chalk.mesh = Particles.keep([&"door doodle"], func() -> Mesh:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * DOODLE_SIZE
		return quad)
	chalk.material_override = Particles.keep([&"door chalk"], func() -> Resource:
		var m := StandardMaterial3D.new()
		m.albedo_texture = DOODLE
		m.albedo_color = Color("f6f2e6")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		return m)
	chalk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chalk.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.BACK, 0.07), Vector3(box.get_center().x, DOODLE_AT, BACK - THICK - 0.004))
	back.add_child(chalk)
	return back

## Kanadın arka yüzünün çevresi (x, y).
static func _outline(model: Mesh) -> PackedVector2Array:
	var points := PackedVector2Array()
	for surface in model.get_surface_count():
		for v: Vector3 in model.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			if v.z < BACK + 0.01:
				points.append(Vector2(v.x, v.y))
	var hull := Geometry2D.convex_hull(points)
	hull.remove_at(hull.size() - 1)   # sonu başıyla aynıdır
	return hull

static func _planks(outline: PackedVector2Array, wood: Color) -> ArrayMesh:
	var pen := LowPoly.new()
	# Levhalar (x, z) düzleminde çizilir; +Y'si kapının arkasına bakacak biçimde dikilir.
	pen.place = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Vector3(0, 0, BACK))
	var box := Rect2(outline[0], Vector2.ZERO)
	for point in outline:
		box = box.expand(point)
	var count := roundi(box.size.x / PLANK)
	var wide := box.size.x / count
	for i in count:
		var plank := Rect2(box.position.x + wide * i + GAP / 2.0, box.position.y, wide - GAP, box.size.y)
		var corners := PackedVector2Array([plank.position, Vector2(plank.end.x, plank.position.y), plank.end, Vector2(plank.position.x, plank.end.y)])
		for part in Geometry2D.intersect_polygons(corners, outline):
			pen.slab(part, 0.0, THICK * (0.75 if i % 2 else 1.0), wood.darkened([0.0, 0.12, 0.05, 0.18, 0.08, 0.14][i % 6]))
	for y in STRAPS:
		var strap := Rect2(box.position.x + 0.05, y, box.size.x - 0.1, 0.13)
		pen.slab(PackedVector2Array([strap.position, Vector2(strap.end.x, strap.position.y), strap.end, Vector2(strap.position.x, strap.end.y)]), 0.0, THICK * 1.5, LowPoly.IRON)
		for i in count:
			pen.slab(LowPoly.disc(Vector2(box.position.x + wide * (i + 0.5), y + 0.065), 0.028, 6), 0.0, THICK * 1.9, LowPoly.IRON.lightened(0.25))
	return pen.commit()
