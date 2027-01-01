extends TestCase
## Saklanma yerlerinin süsleri: her şatonunki ayrıdır, saklananın gözünü ve açılan kapağı kapatmaz; taklit sandık ele vermez.

const KINDS: Array[StringName] = [&"crown", &"chest", &"lid", &"pelmet"]
## Süsü taşıyan düğümün adı ve hangi modelin içinde durduğu.
const WORN: Dictionary[StringName, Array] = {
	HidingLooks.WARDROBE: [["wardrobe_crest", &"crown"]],
	HidingLooks.CHEST: [["Chest", &"chest"], ["Lid", &"lid"]],
	HidingLooks.CURTAIN: [["Pelmet", &"pelmet"]],
	HidingLooks.BED: [],
}
const TIMBER := preload("res://visuals/materials/joinery.gdshader")
const DOOR := Vector2(0.10, 2.14)        # m, dolap kapağının altı ve üstü
const DOOR_FRONT := 0.41                 # m, kapalı kapağın önü
const SLIT := Vector2(0.70, 0.82)        # m, sandığın içinden bakılan aralık
const RIM := 0.03                        # m, kapağın kenarı, menteşesinden; süsü bundan aşağı sarkmaz
const LOCK := 0.12                       # m, aralığın ortasında kilidin dili durur
const CHEST_FRONT := 0.42
const EYE_ABOVE := 0.20                  # m, en kısa oyuncunun gözünün altı
const PROUD := 0.05                      # m, göz hizasındaki süsün öne çıkabildiği

func _castle(day: int) -> Level:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	return castle

func _points(mesh: Mesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]

func test_every_castle_hides_you_in_its_own_way() -> void:
	var stains: Array[Color] = []
	var meshes: Array[Mesh] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		check("%d. şatonun boyası başkasınınki" % day, theme.stain not in stains)
		stains.append(theme.stain)
		for kind in KINDS:
			var mesh := HidingLooks.part(theme, kind)
			check("%d. şatonun süsü başkasınınki: %s" % [day, kind], mesh not in meshes)
			meshes.append(mesh)
		var castle := _castle(day)
		HidingLooks.dress(castle, theme)
		CastlePaint.upholster(castle, theme)
		var seen: Dictionary[StringName, int] = {}
		for piece: Node3D in castle.find_children("*", "Node3D", true, false):
			var model := PieceLooks.name_of(piece)
			if model not in WORN:
				continue
			seen[model] = seen.get(model, 0) + 1
			for worn: Array in WORN[model]:
				var one := piece.find_child(worn[0], true, false) as MeshInstance3D
				check("%d. şatoda %s çıplak kaldı" % [day, model], one and one.mesh == HidingLooks.part(theme, worn[1]))
			for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
				var paint := mesh.material_override as ShaderMaterial
				check("%d. şatoda %s boyanmadı" % [day, mesh.name], paint and paint.shader == TIMBER and is_equal_approx(paint.get_shader_parameter(&"stained"), theme.stain.a))
		for model: StringName in [HidingLooks.WARDROBE, HidingLooks.CHEST, HidingLooks.CURTAIN]:
			check("%d. şatoda %s yok" % [day, model], seen.get(model, 0) > 0)
		castle.free()

## Kapağın üstündeki süs kapakla birlikte döner.
func test_lid_ornaments_open_with_the_lid() -> void:
	var stage := Node3D.new()
	add_child(stage)
	stage.add_child(LevelKit.create(HidingLooks.CHEST))
	HidingLooks.dress(stage, CastleThemes.for_day(6))
	check("kapağın süsü gövdede duruyor", stage.find_child("Lid", true, false).get_parent().name == &"chest_lid")
	stage.free()

func test_ornaments_leave_the_way_and_the_view_clear() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var wrong := 0
		for p in _points(HidingLooks.part(theme, &"crown")):
			wrong += int(p.z > DOOR_FRONT and p.y > DOOR.x and p.y < DOOR.y or p.y > 2.85 or absf(p.x) > 0.66)
		equal("%d. şatoda dolabın süsü kapağa değiyor ya da tavana çok yakın, köşe" % day, wrong, 0)
		wrong = 0
		for p in _points(HidingLooks.part(theme, &"chest")):
			wrong += int(p.y > SLIT.x and absf(p.x) > LOCK or p.y > EYE_ABOVE and p.z > CHEST_FRONT + PROUD)
		equal("%d. şatoda sandığın önü gözün içine giriyor, köşe" % day, wrong, 0)
		wrong = 0
		for p in _points(HidingLooks.part(theme, &"lid")):
			wrong += int(p.y < RIM or p.y > 0.50)
		equal("%d. şatoda kapağın süsü içeriden bakanın önüne sarkıyor, köşe" % day, wrong, 0)
		check("%d. şatoda korniş ayrılan yere sığmıyor" % day, HidingLooks.PELMET.encloses(HidingLooks.part(theme, &"pelmet").get_aabb()))

## Kornişin önüne kadife ya da tavandan sarkan gelmez.
func test_nothing_covers_the_pelmets() -> void:
	for day in range(1, Castles.count() + 1):
		var castle := _castle(day)
		var layout := castle.layout
		var boxes := HidingLooks.pelmets(layout)
		check("%d. şatoda hiç perde yok" % day, not boxes.is_empty())
		for spot in Treasury.swags(layout):
			check("%d. şatoda kadife kornişin üstünde: %s" % [day, spot.origin], not boxes.any((spot * TreasuryMesh.SWAG).intersects))
		castle.free()

## Taklit sandık da aynı boyayı, aynı süsleri aynı yerde taşır; iki kez giydirilmez. Gövdesi, gerçeğinin son çizimindendir:
## eskisinden kalınca tahtasının damarı başka yöne gidiyor, kendini ele veriyordu.
func test_the_mimic_looks_like_the_real_chest() -> void:
	var theme := CastleThemes.for_day(9)
	var stage := Node3D.new()
	add_child(stage)
	var chest := LevelKit.create(HidingLooks.CHEST)
	stage.add_child(chest)
	HidingLooks.dress(stage, theme)
	var mimic := (load("res://assets/characters/mimic.glb") as PackedScene).instantiate() as Node3D
	stage.add_child(mimic)
	HidingLooks.disguise(mimic, theme)
	HidingLooks.disguise(mimic, theme)
	equal("taklidin süsü", mimic.find_children("*", "BoneAttachment3D", true, false).size(), 2)
	await frames(2)
	for part: String in ["Chest", "Lid"]:
		var real := chest.find_child(part, true, false) as MeshInstance3D
		var fake := mimic.find_child(part, true, false) as MeshInstance3D
		if fake is not MeshInstance3D:
			fake = mimic.find_children(part, "MeshInstance3D", true, false)[0]
		check("%s taklitte başka" % part, fake.mesh == real.mesh and (fake.material_override as ShaderMaterial).shader == TIMBER)
		check("%s taklitte %.3f m kaymış" % [part, fake.global_position.distance_to(real.global_position)], fake.global_position.distance_to(real.global_position) < 0.005 and fake.global_basis.is_equal_approx(real.global_basis))
	var body := mimic.find_child("Body", true, false) as MeshInstance3D
	check("taklidin tahtası boyanmadı", (body.get_surface_override_material(0) as ShaderMaterial).shader == TIMBER)
	var known: Dictionary[Vector2i, bool] = {}
	for uv: Vector2 in body.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
		known[Vector2i((uv * 4096.0).round())] = true
	var strange := 0
	var count := 0
	for name: String in ["hide_chest", "chest_lid"]:
		for uv: Vector2 in (chest.find_children(name, "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]:
			count += 1
			strange += int(not known.has(Vector2i((uv * 4096.0).round())))
	check("taklit sandık eski çizimden kalmış (build_models.py mimic): %d köşeden %d'i ayrı" % [count, strange], strange * 50 < count)
	stage.free()
