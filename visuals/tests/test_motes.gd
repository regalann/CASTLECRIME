extends TestCase
## Havada süzülenler: her türün kendi biçimi vardır, söylenen boydadır ve hafiftir.

const M := CastleTheme.Motes
const TRIANGLES := 7500       # bütün tanelerin toplamı; yanından geçilen iki koltuk kadar

func test_each_kind_has_its_own_shape() -> void:
	var seen: Dictionary[Mesh, M] = {}
	for kind: M in CastleMotes.KINDS:
		var size: float = CastleMotes.KINDS[kind][1]
		var mesh := CastleMotes.shape(kind)
		check("%s biçimsiz" % M.find_key(kind), mesh != null and mesh.get_surface_count() == 1)
		check("%s başka bir türün eşi" % M.find_key(kind), not seen.has(mesh))
		seen[mesh] = kind
		var longest := mesh.get_aabb().get_longest_axis_size()
		check("%s boyu %.3f, söylenen %.3f" % [M.find_key(kind), longest, size], longest > size * 0.6 and longest < size * 1.3)
		var count := mesh.get_faces().size() / 3 * (CastleMotes.KINDS[kind][0] as int)
		check("%s ağır: %d üçgen" % [M.find_key(kind), count], count <= TRIANGLES)
	equal("tür", CastleMotes.KINDS.size(), M.size())

## Yüzü kameraya dönen baloncuk ve hayalet baş aşağı durmaz, ötekiler döner.
func test_those_with_a_face_stay_upright() -> void:
	for day in range(1, Castles.count() + 1):
		var motes := CastleMotes.new()
		add_child(motes)
		motes.setup(CastleThemes.for_day(day))
		var process := motes.process_material as ParticleProcessMaterial
		var paint := motes.material_override as BaseMaterial3D
		var facing := CastleThemes.for_day(day).motes in CastleMotes.FACING
		equal("%d. şatoda süzülenin yüzü kameraya döner" % day, paint.billboard_mode == BaseMaterial3D.BILLBOARD_PARTICLES, facing)
		check("%d. şatoda süzülen baş aşağı" % day, not facing or process.angle_max < 30.0)
		check("%d. şatoda süzülen ters yüzünden görünmez" % day, paint.cull_mode == BaseMaterial3D.CULL_DISABLED)
		motes.free()
