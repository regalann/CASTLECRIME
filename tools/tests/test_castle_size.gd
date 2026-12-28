extends TestCase
## docs/satolar.md 5. bölüm: bir şatonun kendine özgü dosyaları en çok 20 MB olur.

const MB := 1024.0 * 1024.0

func test_own_files_stay_under_limit() -> void:
	var files: Dictionary[String, Array] = {}
	for path in CastleList.PATHS:
		var castle := (load(path) as PackedScene).instantiate()
		add_child(castle)
		await frames(2)
		files[path] = CastleSize.files_of(castle)
		castle.queue_free()
		await frames(1)
	var own := CastleSize.own_files(files)
	for path in files:
		var own_bytes := CastleSize.bytes_of(own[path])
		print("  %s: kendine özgü %.2f MB, toplam %.2f MB" % [path.get_file(), own_bytes / MB, CastleSize.bytes_of(files[path]) / MB])
		check("%s kendine özgü dosyaları %.1f MB, sınır 20 MB" % [path, own_bytes / MB], own_bytes <= CastleSize.MAX_OWN_BYTES)

func test_finds_linked_and_runtime_files() -> void:
	var castle := (load(CastleList.PATHS[0]) as PackedScene).instantiate()
	# Şatonun çalışırken yüklediği modelin yerine geçer.
	castle.add_child((load("res://assets/loot/crown.glb") as PackedScene).instantiate())
	var crate := MeshInstance3D.new()
	crate.mesh = _first_mesh((load("res://assets/furniture/chest.glb") as PackedScene).instantiate())
	castle.add_child(crate)
	add_child(castle)
	var files := CastleSize.files_of(castle)
	for path in [CastleList.PATHS[0], "res://levels/level.gd", "res://assets/loot/crown.glb", "res://assets/furniture/chest.glb"]:
		check("%s bulundu" % path, path in files)
	castle.queue_free()

func test_shared_files_belong_to_no_castle() -> void:
	var own := CastleSize.own_files({ "a": ["ortak", "a1", "a2"], "b": ["ortak", "b1"] })
	equal("a", own["a"], ["a1", "a2"])
	equal("b", own["b"], ["b1"])

func test_counts_imported_size() -> void:
	var model := "res://assets/loot/crown.glb"
	check("model boyutu okundu", CastleSize.packed_bytes(model) > 0)
	check("içe aktarılmış dosya sayıldı", CastleSize.packed_bytes(model) != FileAccess.get_size(model))
	equal("betik boyutu", CastleSize.packed_bytes("res://levels/level.gd"), FileAccess.get_size("res://levels/level.gd"))

func _first_mesh(scene: Node) -> Mesh:
	var mesh := (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	scene.free()
	return mesh
