extends TestCase
## Her şatonun kendi meşalesi ve avizesi: yalnız onun duvarında ve tavanında durur, alevin ve ışığın yerini oynatmaz.

const FLAME := Vector3(0.0, 0.46, 0.27)   # alevin dibi, meşalenin eksenlerinde
const FLAME_WIDE := 0.04                  # m, alevin dibinin yarı eni
const HOLDER := 0.19                      # m, ağzın alevin ekseninden en uzak yeri
const REACH := 0.495                      # m, meşalenin duvardan uzandığı en çok yer
const HALF := 0.222                       # m, yarı eni
const LOW := -0.308                       # m, altı
const LEAST_HEADROOM := 2.65              # m, avizenin altı yerden en az bu kadar yüksekte

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _pieces(root: Node, model: StringName) -> Array[Node3D]:
	var out: Array[Node3D] = []
	out.assign(root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) == model))
	return out

func _own(model: String) -> Mesh:
	return LowPoly.model(StringName("props/" + model))

func _points(mesh: Mesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func test_every_castle_lights_its_own_torch() -> void:
	var meshes: Array[Mesh] = [_own("torch_mounted")]
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var mesh := _own("torch_%s" % theme.door)
		check("%d. şatonun meşalesi başkasınınki" % day, mesh not in meshes)
		meshes.append(mesh)
		var castle := _castle(day)
		PieceLooks.light(castle, theme)
		var torches := _pieces(castle, PieceLooks.TORCH)
		check("%d. şatoda meşale yok" % day, not torches.is_empty())
		for torch in torches:
			equal("%d. şatoda başka meşale" % day, (torch.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, mesh)
		castle.free()
	var yard := Node3D.new()
	add_child(yard)
	yard.add_child(LevelKit.create(PieceLooks.TORCH))
	PieceLooks.light(yard, CastleThemes.for_day(Castles.HIDEOUT))
	equal("üssün meşalesi değişti", (yard.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, meshes[0])
	yard.free()

## Alev bütün şatolarda aynı yerde yanar; meşalenin ağzı oraya gelmeli, içi boş kalmalı.
func test_every_torch_holds_the_flame() -> void:
	for day in range(1, Castles.count() + 1):
		var name := "torch_%s" % CastleThemes.for_day(day).door
		var box := _own(name).get_aabb()
		check("%s duvarın içinde" % name, box.position.z > -0.001)
		check("%s odaya taşıyor: %s" % [name, box], box.end.z < REACH and box.position.x > -HALF and box.end.x < HALF and box.position.y > LOW)
		var rim := -INF
		for at in _points(_own(name)):
			var far := Vector2(at.x - FLAME.x, at.z - FLAME.z)
			if far.length() < HOLDER and far.y > absf(far.x):
				rim = maxf(rim, at.y)
			check("%s alevin içinde: %s" % [name, at], at.y < FLAME.y + 0.02 or far.length() > FLAME_WIDE)
		check("%s alevin dibini açıkta bırakıyor: %.3f" % [name, rim], rim > FLAME.y - 0.02)

func test_every_hall_hangs_its_own_chandelier() -> void:
	var frames: Array[Mesh] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var castle := _castle(day)
		var hung: Array[Node3D] = []
		for model in PieceLooks.CHAINS:
			hung.append_array(_pieces(castle, model))
		var burning: Array[Node] = []
		for piece in hung:
			burning.append(piece.find_child(PieceLooks.FLAMES, true, false))
		PieceLooks.light(castle, theme)
		for i in hung.size():
			var frame := hung[i].find_child(PieceLooks.FRAME, true, false) as MeshInstance3D
			check("%d. şatonun avizesi çizilmemiş" % day, frame != null)
			if frame == null:
				continue
			if i == 0:
				check("%d. şatonun avizesi başkasınınki" % day, frame.mesh not in frames)
				frames.append(frame.mesh)
			var flames := hung[i].find_child(PieceLooks.FLAMES, true, false) as MeshInstance3D
			equal("%d. şatoda avizenin kolu başka aleve bağlı" % day, flames, burning[i])
			var body := frame.global_transform * frame.mesh.get_aabb()
			var fire := flames.global_transform * flames.mesh.get_aabb()
			check("%d. şatoda mumlar avizenin dışında" % day, body.grow(0.10).encloses(fire) and fire.position.y > body.position.y)
			var chain := hung[i].find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
			near("%d. şatoda avize zincirinden kopuk" % day, body.end.y, (chain.global_transform * chain.mesh.get_aabb()).position.y, 0.03)
			var room := castle.layout.room_by_id(castle.layout.room_at(hung[i].global_position + Vector3.DOWN * 2.0))
			check("%d. şatoda avize başa değiyor: %.2f" % [day, body.position.y - room.floor_y()], body.position.y - room.floor_y() > LEAST_HEADROOM)
			# Gövdenin boyasını lambasına göre koyultan gölgelendirici ışığın gerçek yerini bilmeli
			var lamp := (frame.material_override as ShaderMaterial).get_shader_parameter(&"lamp") as Vector3
			var marks := castle.markers(LevelMarker.Kind.LIGHT).filter(func(m: LevelMarker) -> bool: return m.model == hung[i])
			var light := (marks[0] as LevelMarker).global_position + CastleLights.KINDS[&"chandelier"].offset as Vector3
			check("%d. şatoda avize ışığını başka yerde sanıyor" % day, (frame.global_transform * lamp).distance_to(light) < 0.02)
		castle.free()
	check("avizeli şato kalmadı", frames.size() >= 8)
