class_name WallHangings
extends Node3D
## Duvarlara asılan flamalar, kar yağan şatoda da saçaklardan sarkan buzlar. Çarpışmaları yoktur. Planın kendi koyduğu
## sancakları da şatonun rengine boyar (`fly`).
## Yerlerini plandan bulur: önünde mobilya, raf, tablo, kol, merdiven veya açık kapı kanadı olan duvara asılmaz.

const BANNER_WALLS: Array[StringName] = [&"wall", &"wall_arched"]
const SPARE := 0.25           # m, flamanın çevresinde boş kalması gereken pay
const OFF_WALL := 0.11        # m, duvardan çıkan taşlar kumaşı delmesin
const HUNG_ABOVE := 1.2       # m, bundan yukarıdaki parça duvara asılıdır; oyuncu sayısına göre yükselip alçalabilir
const EAVE := Vector3(0.0, 3.52, 0.38)     # duvarın dibinden
const ICE_WIDTH := 2.0
const BANNERS := "res://assets/props/banner_"
const PILLAR := "res://assets/structure/pillar_decorated"
## Armanın eni ve ortasının yüksekliği, modelin dibinden (m).
const ON_BANNER := Vector2(0.86, 1.90)
const ON_PILLAR := Vector2(0.75, 2.115)
const NOWHERE := Vector2(0.01, -9.0)       # arması olmayan kumaş; önünde zaten kalkan vardır

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var banner := _banner(theme)
	var cloth := _cloth(theme)
	for spots: Array[Transform3D] in LowPoly.by_room(layout, banner_spots(layout, LevelKit.bounds(banner))):
		add_child(_many(banner, spots, cloth))
	if theme.weather == CastleTheme.Weather.SNOW:
		for spots: Array[Transform3D] in LowPoly.by_room(layout, icicle_spots(layout)):
			add_child(icicles(spots))

static func _banner(theme: CastleTheme) -> StringName:
	return StringName("props/%s" % theme.banner)

## Şatonun armasını taşıyan flamalar. Yeri duvarın dibinin ortasından `OFF_WALL` önüdür.
static func banners(theme: CastleTheme, spots: Array[Transform3D]) -> MultiMeshInstance3D:
	return _many(_banner(theme), spots, _cloth(theme))

## Planın astığı sancaklar ve sancaklı sütunlar da şatonun rengini ve armasını taşır. Boyanan parça sayısını döndürür.
static func fly(castle: Node, theme: CastleTheme) -> int:
	var count := 0
	var paints: Dictionary[Vector2, ShaderMaterial] = {}
	for mesh: MeshInstance3D in castle.find_children("*", "MeshInstance3D", true, false):
		var path := mesh.mesh.resource_path if mesh.mesh else ""
		if path.begins_with(BANNERS):
			if "_blue" in path:   # gölgelendirici kırmızıyı boyar; mavisi kırmızısının eşidir
				mesh.mesh = LowPoly.model(StringName(path.get_slice("::", 0).trim_prefix("res://assets/").trim_suffix(".glb").replace("_blue", "_red")))
			var where := NOWHERE if "_shield" in path else ON_BANNER
			if not paints.has(where):
				paints[where] = _cloth(theme, where)
			mesh.material_override = paints[where]
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # kıpırdayan kumaş ışığın gölgesini her karede yeniden çizdirir
			count += 1
		elif path.begins_with(PILLAR):
			if not paints.has(ON_PILLAR):
				paints[ON_PILLAR] = _cloth(theme, ON_PILLAR)
				paints[ON_PILLAR].shader = preload("../materials/cloth_still.gdshader")
			for surface in mesh.mesh.get_surface_count():
				if mesh.mesh.surface_get_material(surface).resource_name == "treasure":
					mesh.set_surface_override_material(surface, paints[ON_PILLAR])
					count += 1
	return count

static func icicles(spots: Array[Transform3D]) -> MultiMeshInstance3D:
	return _many(&"decor/icicles", spots)

## Flamaların yerleri: her odada boş duvarlara birer atlayarak, bir de avluya bakan cepheye.
## `size` flamanın kutusudur; modelin başlangıcı duvarın ortasıdır.
static func banner_spots(layout: LevelLayout, size: AABB) -> Array[Transform3D]:
	var taken := kept_clear(layout)
	var out: Array[Transform3D] = []
	var hung: Dictionary[Array, bool] = {}
	for face in CastleWalls.faces(layout):
		if face.model not in BANNER_WALLS or not _deserves_banner(layout, face):
			continue
		var place := [face.key, face.at.basis.z.round()]
		var before := [face.key - Vector4i(0, 0, 0, 1), place[1]]
		var room_needed := face.at * size.grow(SPARE)
		if hung.has(before) or taken.any(func(box: AABB) -> bool: return box.intersects(room_needed)):
			continue
		hung[place] = true
		out.append(face.at.translated_local(Vector3(0, 0, OFF_WALL)))
	return out

## Duvara bir şey asılınca kapanmaması gereken yerler: planın koydukları ve aynalar.
static func kept_clear(layout: LevelLayout) -> Array[AABB]:
	var out := in_use(layout)
	for stand in Mirrors.stands(layout):
		out.append(stand.box())
	return out

## Planın koydukları: mobilya, eşya, kol, merdiven, açılan kapının kanadı.
static func in_use(layout: LevelLayout) -> Array[AABB]:
	var out := DoorLeaf.when_open(layout)
	for p in layout.pieces:
		out.append(_reach_of(p.box(), layout.room_by_id(p.room)))
	for p in layout.points:
		if p.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.SWITCH, LevelMarker.Kind.HAZARD, LevelMarker.Kind.STATION]:
			var box := AABB(p.pos, Vector3.ZERO).grow(0.5)
			if p.kind == LevelMarker.Kind.LOOT:
				# Sarkaçlı saat gibi boylu eşya önünde durduğu duvarı da kapatır.
				box = box.expand(p.pos + Vector3.UP * (LevelKit.bounds(StringName("loot/%s" % p.tag)).end.y - LevelMarker.GRIP))
			out.append(_reach_of(box, layout.room_by_id(p.room)))
	for s in layout.stairs:
		out.append(s.box())
	return out

static func _deserves_banner(layout: LevelLayout, face: CastleWalls.Face) -> bool:
	if CastleWalls.is_outdoors(face.front):
		# Yalnızca avludan görünen cephe: önü bahçe, arkası şatonun içi.
		var below := layout.occupant(0, face.cell.x, face.cell.y)
		return below != null and below.open_sky and not CastleWalls.is_outdoors(face.back)
	# Kendi askısı olan odanın duvarı ona kalır.
	return not face.front.dead_end and face.front.floor_model != LevelLayout.DIRT and RoomSets.pegs_of(face.front).is_empty()

## Parçanın kapladığı yer; asılı olan, rafı gezdiği için odanın bütün yüksekliğini tutar.
static func _reach_of(box: AABB, room: LevelLayout.Room) -> AABB:
	if box.position.y < room.floor_y() + HUNG_ABOVE:
		return box
	return AABB(Vector3(box.position.x, room.floor_y(), box.position.z), Vector3(box.size.x, room.height, box.size.z))

## Buzların yerleri: gökyüzüne bakan her saçakta yan yana iki tane, boyları birbirini tutmaz.
static func icicle_spots(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var doors := Doorcases.views(layout)   # kapının alınlığı kendi karını taşır
	for face in CastleWalls.faces(layout):
		var below := layout.occupant(0, face.cell.x, face.cell.y)
		if not CastleWalls.is_outdoors(face.front) or below == null or not below.open_sky:
			continue
		if not doors.any((face.at * AABB(EAVE, Vector3.ZERO).grow(0.1)).intersects):
			out.append_array(eave(face.at))
	return out

## Bir duvarın saçağındaki iki buz; `at` duvarın dibinin ortası, +Z'si dışarı.
static func eave(at: Transform3D) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for side: float in [-0.5, 0.5]:
		var spot := at.translated_local(EAVE + Vector3(side * ICE_WIDTH, 0, 0))
		var odd := absi(hash(spot.origin.round()))
		spot.basis *= Basis.from_scale(Vector3(-1.0 if odd % 2 else 1.0, 0.55 + 0.15 * (odd / 2 % 5), 1.0))
		out.append(spot)
	return out

## Modelin aynısından çok sayıda; `skin` verilmezse kendi boyasıyla.
static func _many(kind: StringName, spots: Array[Transform3D], skin: Material = null) -> MultiMeshInstance3D:
	var model := LevelKit.create(kind)
	var source := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var places: Array[Transform3D] = []
	for spot in spots:
		places.append(spot * source.transform)
	var node := LowPoly.many(source.mesh, places, skin)
	model.free()
	return node

static func _cloth(theme: CastleTheme, emblem := ON_BANNER) -> ShaderMaterial:
	var model := LevelKit.create(_banner(theme))
	var own := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.surface_get_material(0) as BaseMaterial3D
	model.free()
	var m := ShaderMaterial.new()
	m.shader = preload("../materials/cloth.gdshader")
	m.set_shader_parameter(&"atlas", own.albedo_texture)
	m.set_shader_parameter(&"finish", own.roughness_texture)
	m.set_shader_parameter(&"cloth", theme.cloth)
	m.set_shader_parameter(&"thread", theme.thread)
	m.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % theme.emblem))
	m.set_shader_parameter(&"emblem_size", emblem.x)
	m.set_shader_parameter(&"emblem_at", emblem.y)
	return m
