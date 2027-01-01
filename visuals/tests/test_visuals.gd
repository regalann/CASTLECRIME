extends TestCase
## Görünümün oyuna uyduğunu denetler: temalar tam, ışıklar yerinde, efektler doğru olayda çıkar ve silinir.

const VISUALS := preload("res://visuals/visuals.tscn")

class Lamp extends Marker3D:
	var tag: StringName
	var model: Node3D

class Cat extends Node3D:
	var cat_id := 3

class Body extends Node3D:
	var body_height := 1.85

var visuals: Node3D
var atmosphere: CastleAtmosphere
var effects: WorldEffects

func before_each() -> void:
	visuals = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")
	effects = visuals.get_node(^"Effects")

func test_every_castle_has_a_theme() -> void:
	equal("tema sayısı", CastleThemes.LIST.size(), Castles.count())
	var fields := CastleTheme.new().get_property_list().map(func(p: Dictionary) -> String: return p.name)
	for day in range(1, Castles.count() + 1):
		equal("%d. günün teması" % day, CastleThemes.for_day(day).id, Castles.for_day(day).id)
		for field: String in CastleThemes.LIST[day - 1]:
			check("%d. temada bilinmeyen alan: %s" % [day, field], field in fields)

func test_grey_castle_is_lit() -> void:
	var castle: Level = (load(CastleList.scene_for_day(1)) as PackedScene).instantiate()
	add_child(castle)
	await castle.wait_navigation()
	EventBus.castle_ready.emit(1)
	check("şato giydirilmedi", atmosphere.lights != null)
	for r in castle.layout.rooms:
		if not r.open_sky:
			var center := castle.to_global(Vector3(r.rect.get_center().x, 1.5, r.rect.get_center().y))
			var reached := atmosphere.lights.lamps().any(func(l: OmniLight3D) -> bool: return l.global_position.distance_to(center) < l.omni_range)
			check("%s karanlık" % r.id, reached)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	check("eski şatonun ışıkları kaldı", atmosphere.lights == null)

func test_theme_and_weather_follow_the_day() -> void:
	var room := Node3D.new()
	add_child(room)
	var wall: Node3D = (load("res://assets/structure/wall.glb") as PackedScene).instantiate()
	room.add_child(wall)
	var lamp := Lamp.new()
	lamp.tag = &"torch"
	room.add_child(lamp)
	for day in range(1, Castles.count() + 1):
		atmosphere.dress_with(room, day, [lamp], [AABB(Vector3.ZERO, Vector3(10, 4, 10))])
		await frames(1)
		equal("%d. günün teması" % day, atmosphere.theme.id, Castles.for_day(day).id)
		equal("%d. gün ışık sayısı" % day, atmosphere.lights.lamps().size(), 1)
		var weathers := atmosphere.find_children("*", "CastleWeather", true, false).size()
		equal("%d. gün hava" % day, weathers, 0 if atmosphere.theme.weather == CastleTheme.Weather.CLEAR else 1)
	var mesh := wall.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	check("duvar boyanmadı", mesh.get_surface_override_material(0) is ShaderMaterial)

func test_only_nearest_lamps_cast_shadows() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var lamps: Array[Marker3D] = []
	for i in 12:
		var lamp := Lamp.new()
		lamp.tag = &"torch"
		add_child(lamp)
		lamp.position = Vector3(i * 4.0, 2.0, 0.0)
		lamps.append(lamp)
	atmosphere.quality = CastleAtmosphere.Quality.MEDIUM
	atmosphere.dress_with(visuals, 1, lamps, [])
	await frames(2)
	var casting := atmosphere.lights.lamps().map(func(l: OmniLight3D) -> bool: return l.shadow_enabled)
	equal("gölge düşüren ışık", casting.count(true), CastleAtmosphere.SHADOWS[CastleAtmosphere.Quality.MEDIUM])
	check("en yakın ışık gölgesiz", casting[0])
	check("en uzak ışık gölgeli", not casting[11])

## Yürürken yakındaki alevler değişir; gölgeleri bir karede belirip kaybolmaz.
func test_lamp_shadows_fade_while_walking() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var lamps: Array[Marker3D] = []
	for i in 12:
		var lamp := Lamp.new()
		lamp.tag = &"torch"
		add_child(lamp)
		lamp.position = Vector3(i * 4.0, 2.0, 0.0)
		lamps.append(lamp)
	atmosphere.quality = CastleAtmosphere.Quality.MEDIUM
	atmosphere.dress_with(visuals, 1, lamps, [])
	var lights := atmosphere.lights
	lights.set_process(false)
	_pass(lights, CastleLights.SHADOW_FADE + 0.1)
	near("yakındaki alevin gölgesi soluk", lights.lamps()[0].shadow_opacity, 1.0)
	camera.position.x = 44.0
	var last := lights.lamps().map(func(l: OmniLight3D) -> float: return l.shadow_opacity)
	for i in 60:
		_pass(lights, 1.0 / 60.0)
		for k in last.size():
			var now := lights.lamps()[k].shadow_opacity
			check("%d. alevin gölgesi sıçradı: %s" % [k, absf(now - last[k])], absf(now - last[k]) < 0.05)
			last[k] = now
	check("arkada kalan alev gölge düşürüyor", not lights.lamps()[0].shadow_enabled)
	near("öndeki alevin gölgesi soluk", lights.lamps()[11].shadow_opacity, 1.0)

func _pass(lights: CastleLights, seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		lights._process(1.0 / 60.0)

func test_awake_owner_alarms_the_lights() -> void:
	atmosphere.dress_with(visuals, 1, [], [])
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	await frames(10)
	check("alevler telaşlanmadı", atmosphere.lights.alarm > 0.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	await frames(30)
	near("alevler sakinleşmedi", atmosphere.lights.alarm, 0.0)

class Hazard extends Lamp:
	var id := 0
	var zone: AABB
	var settings := {}

func _hazard(tag: StringName) -> Marker3D:
	var hazard := Hazard.new()
	hazard.tag = tag
	hazard.id = 7
	hazard.zone = AABB(Vector3(0, 0, 0), Vector3(8, 3, 8))
	add_child(hazard)
	return hazard

func test_tide_reaches_the_rule_depth_and_leaves() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.position = Vector3(4, 1.2, 4)
	atmosphere.dress_with(visuals, 6, [], [])
	atmosphere.add_hazards([_hazard(&"tide")])
	var water := atmosphere.zones.waters[0]
	await frames(2)
	check("su baştan görünüyor", not water.visible)
	EventBus.castle_cycle_changed.emit(&"tide", true)
	await frames(roundi(TideWater.RISE_TIME * 60.0) + 20)
	near("su yüksekliği", water.global_position.y, CastleTuning.TIDE_DEPTH)
	near("su altı görüşü", atmosphere.air.environment.fog_density, CastleAir.UNDERWATER_FOG)
	EventBus.castle_cycle_changed.emit(&"tide", false)
	await frames(roundi(TideWater.RISE_TIME * 60.0) + 20)
	check("su çekilmedi", not water.visible)
	near("görüş düzelmedi", atmosphere.air.environment.fog_density, atmosphere.theme.fog_density)

func test_fog_matches_the_rule_height_and_clears() -> void:
	atmosphere.dress_with(visuals, 9, [], [])
	atmosphere.add_hazards([_hazard(&"fog"), _hazard(&"wind"), _hazard(&"gold_floor"), _hazard(&"mimic")])
	var fog := atmosphere.zones.fogs[7]
	near("sisin tepesi", fog.global_position.y + (fog.mesh as BoxMesh).size.y / 2.0, CastleTuning.FOG_TOP)
	EventBus.obstacle_state_changed.emit(7, &"fog", 1)
	await frames(roundi(HazardZones.FOG_FADE * 60.0) + 20)
	near("sis dağılmadı", (fog.material_override as ShaderMaterial).get_shader_parameter(&"amount"), 0.0)
	EventBus.castle_cycle_changed.emit(&"wind", true)
	check("rüzgâr esmiyor", atmosphere.zones.winds[0].blowing)

## Kimin bezinin yüzünde olduğunu etkileşim söyler (interact/tests/test_fog_net.gd); burada takılışı denenir.
func test_the_wet_rag_covers_the_mouth_but_not_the_own_camera() -> void:
	atmosphere.dress_with(visuals, 9, [], [])
	atmosphere.add_hazards([_hazard(&"wind")])
	check("sissiz şatoda bekleyen bez", atmosphere.zones.masks == null)
	atmosphere.add_hazards([_hazard(&"fog")])
	var masks := atmosphere.zones.masks
	var body: PlayerBody = (load("res://animation/thief_player.tscn") as PackedScene).instantiate()
	add_child(body)
	for k in 2:   # her karede sorulur, bir bez takılır
		masks.show_on(body, 5, true)
	await frames(roundi(FogMasks.TIE * 60.0) + 10)
	var mask := masks.mask_of(5)
	var head := WorldEffects.view_of(body).bone_socket(&"Head")
	equal("yüzdeki bez", head.get_children().filter(func(n: Node) -> bool: return n.scene_file_path == FogMasks.MASK.resource_path).size(), 1)
	check("bez yerine oturmadı: %s" % mask.transform, mask.transform.is_equal_approx(FogMasks.FACE))
	var box := ItemCatalog.bounds(mask)
	check("ağzı örtmüyor: %s" % box, (FogMasks.FACE * box).has_point(Vector3(0.0, 0.10, 0.20)))
	var cloth: GeometryInstance3D = mask.find_children("*", "GeometryInstance3D", true, false)[0]
	equal("arkadaşlar görür", cloth.layers, 1)
	var rig: PlayerRig = (load("res://gameplay/player_rig.tscn") as PackedScene).instantiate()
	body.add_child(rig)
	rig.camera.make_current()
	await frames(2)
	masks.show_on(body, 5, true)
	equal("takan yalnızca aynada görür", cloth.layers, ThiefView.REFLECTED)
	masks.show_on(body, 5, false)
	await frames(roundi(FogMasks.UNTIE * 60.0) + 10)
	check("sisten çıkınca iner", masks.mask_of(5) == null and not is_instance_valid(mask))
	body.free()

func test_gong_pulses_only_while_ringing() -> void:
	atmosphere.dress_with(visuals, 3, [], [])
	atmosphere.add_hazards([_hazard(&"clock_gong")])
	EventBus.castle_cycle_changed.emit(&"clock_gong", true)
	await frames(5)
	check("çan halkası yok", atmosphere.zones.get_child_count() > 0)
	EventBus.castle_cycle_changed.emit(&"clock_gong", false)
	await frames(150)
	equal("halka kaldı", atmosphere.zones.get_child_count(), 0)

func test_the_frame_of_a_case_outlives_its_glass() -> void:
	var looks: Array[Mesh] = []
	for day: int in [5, 7]:
		var case := _hazard(&"glass") as Hazard
		case.zone = AABB()
		case.position = Vector3(2, 1.05, 3)
		case.settings = { "loot": [4] }
		atmosphere.dress_with(visuals, day, [], [])
		atmosphere.add_hazards([case])
		var frames_: Array[Node] = atmosphere.zones.find_children(CaseFrame.PART, "MeshInstance3D", true, false)
		equal("%d. günün vitrin çerçevesi" % day, frames_.size(), 1)
		var frame: MeshInstance3D = frames_[0]
		var box := frame.global_transform * frame.get_aabb()
		var size := CaseFrame.glass_size(case)
		check("cam çerçevesinden taşıyor", box.grow(0.001).encloses(AABB(case.position - Vector3(size.x, 0, size.z) * 0.5, size)))
		check("tepsi kaidenin tablasını sarmıyor", box.position.y < case.position.y - 0.08)
		equal("çerçeve oyuncuyu durduruyor", frame.find_children("*", "CollisionObject3D", true, false).size(), 0)
		EventBus.obstacle_state_changed.emit(7, &"glass", GlassCase.BROKEN)
		await frames(3)
		check("çerçeve camla birlikte gitti", is_instance_valid(frame) and frame.is_visible_in_tree())
		looks.append(frame.mesh)
		case.free()
	check("buz şatosunun vitrini opera şatosununkiyle aynı", looks[0] != looks[1])

func test_gold_covers_the_noisy_floor() -> void:
	atmosphere.dress_with(visuals, 10, [], [])
	atmosphere.add_hazards([_hazard(&"gold_floor")])
	equal("altın serilmedi", atmosphere.zones.find_children("*", "GoldFloor", false, false).size(), 1)
	var zone := AABB(Vector3(2, 0, 3), Vector3(11, 3, 9))
	var spots := GoldFloor.places(zone, 1)
	var covered := AABB(spots[0].origin, Vector3.ZERO)
	for spot in spots:
		covered = covered.expand(spot.origin)
	check("para alanın dışına taşıyor", zone.grow(0.01).encloses(covered))
	check("alanın kenarı boş", covered.size.x > zone.size.x * 0.9 and covered.size.z > zone.size.z * 0.9)
	equal("yerler her makinede aynı değil", GoldFloor.places(zone, 1), spots)
	var floor_coins := GoldFloor.spread(zone, CastleThemes.for_day(10))
	var count := 0
	var triangles := 0
	for plot: MultiMeshInstance3D in floor_coins.get_children():
		var coin := plot.multimesh.mesh
		var paint := coin.surface_get_material(0) as ShaderMaterial
		check("sikkede şatonun arması yok", (paint.get_shader_parameter(&"emblem") as Texture2D).resource_path.ends_with("/flame.svg"))
		count += plot.multimesh.instance_count
		triangles += plot.multimesh.instance_count * coin.get_faces().size() / 3
		equal("uzaktaki sikke sadeleşmiyor", (RenderingServer.mesh_get_surface(coin.get_rid(), 0).get("lods", []) as Array).size(), 2)
	equal("parçalara bölünürken sikke kayboldu", count, spots.size())
	check("sikkeler ağır", triangles < 100000)
	floor_coins.free()

## Örtü gerçek duvarın dışına taşarsa ardındaki eşya göz önünde kaybolur: örtülen her nokta modelde de dolu olmalı.
func test_walls_hide_rooms_but_not_through_their_openings() -> void:
	for model: String in CastleOccluders.WALLS + CastleOccluders.HOLES.keys():
		var wall: Node3D = (load("res://assets/structure/%s.glb" % model) as PackedScene).instantiate()
		var solid := PackedVector3Array()
		for mesh: MeshInstance3D in wall.find_children("*", "MeshInstance3D", true, false):
			if not String(mesh.name).ends_with("_door"):
				solid.append_array(mesh.mesh.get_faces())
		var covered := 0.0
		for pane in CastleOccluders.panes(CastleOccluders.HOLES.get(StringName(model), Rect2())):
			covered += pane.get_area()
			var inner := pane.grow(-0.06)
			for u: float in [0.0, 0.33, 0.67, 1.0]:
				for v: float in [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]:
					var at := inner.position + inner.size * Vector2(u, v)
					check("%s: örtü %s noktasında duvarın dışında" % [model, at], _is_solid(solid, at))
		check("%s hiçbir şeyi örtmüyor" % model, covered > (2.0 if model == "wall_open_scaffold" else 5.0))
		wall.free()
	var house := Node3D.new()
	add_child(house)
	for model: String in ["wall_doorway", "wall_gated", "floor_wood_large", "wall"]:
		house.add_child((load("res://assets/structure/%s.glb" % model) as PackedScene).instantiate())
	var occluders := CastleOccluders.build(house)
	# Kapının iki yanı ile üstü, döşeme, duvar; parmaklık örtülmez.
	equal("örtü sayısı", (occluders.occluder as ArrayOccluder3D).indices.size() / 6, 5)
	var lowest := 0.0
	for point in (occluders.occluder as ArrayOccluder3D).vertices:
		lowest = minf(lowest, point.y)
	near("duvarın örtüsü alttaki katın tavanına kadar iner", lowest, LevelLayout.CEILING - LevelLayout.STOREY)
	occluders.free()
	check("parçalar boyanmadı", CastlePaint.apply(house, CastleThemes.for_day(1)) >= 4)

## Duvara dik bakan ışın modelin bir yüzüne değiyor mu?
static func _is_solid(faces: PackedVector3Array, at: Vector2) -> bool:
	for i in range(0, faces.size(), 3):
		var a := Vector2(faces[i].x, faces[i].y)
		var b := Vector2(faces[i + 1].x, faces[i + 1].y)
		var c := Vector2(faces[i + 2].x, faces[i + 2].y)
		if Geometry2D.point_is_inside_triangle(at, a, b, c):
			return true
	return false

## Gölge defterinde yer yetmezse fazla gelen alevin gölgesi her karede baştan çizilir ya da hiç çizilmez.
func test_every_shadowed_flame_has_room() -> void:
	for quarter in 4:
		equal("defterin %d. bölümü" % quarter, get_viewport().get_positional_shadow_atlas_quadrant_subdiv(quarter), Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)
	for quality: CastleAtmosphere.Quality in CastleAtmosphere.SHADOWS:
		check("sahibin fenerine yer kalmıyor", CastleAtmosphere.SHADOWS[quality] < CastleLights.SHADOW_ROOM)
	var lights := CastleLights.new()
	add_child(lights)
	lights.use_theme(CastleThemes.for_day(1))
	var camera := Camera3D.new()
	add_child(camera)
	for i in 24:
		lights.add_lamp(&"torch", Transform3D(Basis.IDENTITY, Vector3(i * 2.0, 0, 0)))
	lights.shadow_count = CastleAtmosphere.SHADOWS[CastleAtmosphere.Quality.HIGH]
	lights.cut_to(camera)
	var dark := func() -> int: return lights.lamps().filter(func(l: OmniLight3D) -> bool: return l.shadow_enabled).size()
	equal("yakındaki alevler gölgesiz", dark.call(), lights.shadow_count)
	# Koşarak öteki uca: bırakılanların gölgesi solarken yenileri de gelir.
	var most := 0
	for i in 60:
		camera.position.x = i * 0.8
		lights._process(0.05)
		most = maxi(most, dark.call())
	check("aynı anda %d gölge" % most, most < CastleLights.SHADOW_ROOM)
	for i in 20:
		lights._process(0.05)
	equal("varınca gölge eksik", dark.call(), lights.shadow_count)
	lights.free()
	camera.free()

func test_slow_machine_steps_down_once() -> void:
	var watch := FrameWatch.new()
	var slow := 0
	for i in 200:
		slow += int(watch.is_slow(1.0 / 25.0))
	equal("ısınma süresinde karar verdi", slow, 0)
	for i in 30:
		slow += int(watch.is_slow(1.0 / 25.0))
	equal("yavaş makine", slow, 1)
	watch.restart()
	for i in 1200:
		slow += int(watch.is_slow(1.0 / 60.0))
	equal("hızlı makinede düştü", slow, 1)
	equal("tümleşik kart", CastleAtmosphere.quality_for(RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU), CastleAtmosphere.Quality.LOW)
	atmosphere.choose_quality(CastleAtmosphere.Quality.HIGH)
	check("oyuncunun seçimi ezilebilir", not atmosphere.auto_quality)

func test_levered_chandeliers_start_dark() -> void:
	var castle: Level = (load(CastleList.scene_for_day(4)) as PackedScene).instantiate()
	castle.day = 4
	add_child(castle)
	atmosphere.dress(castle, 4)
	var levers := castle.markers(LevelMarker.Kind.SWITCH).filter(func(m: LevelMarker) -> bool: return m.settings.has("light"))
	check("4. şatoda avize kolu yok", not levers.is_empty())
	# Yüksek odaların dolgu ışığı, hazinenin dev tacı ve yer şamdanları bir ışık noktasından gelmez, sayıya girmez.
	var lit := atmosphere.lights.lamps().filter(func(l: OmniLight3D) -> bool: return String(l.get_parent().name).left(4) not in ["Fill", "Crow", "Cand"])
	equal("yanan ışık", lit.size(), castle.markers(LevelMarker.Kind.LIGHT).size() - levers.size())
	var tall := castle.layout.rooms.filter(func(r: LevelLayout.Room) -> bool: return r.height >= CastleAtmosphere.TALL_ROOM and not r.open_sky)
	check("yüksek odası olan şatoda dolgu ışığı yok", tall.is_empty() or lit.size() < atmosphere.lights.lamps().size())
	castle.free()

class Obstacle extends Node3D:
	var obstacle_id := 5
	var tag := &"soldiers"
	var member_id := 0
	var unwound := false
	var sign_height := 1.0

## Ekran kartı Vulkan bilmeyen bilgisayarda oyun yedek çiziciyle açılır. O çizici, kendi verisi olup rengi olmayan
## tekrarlı parçaları simsiyah çizer, derinliği de başka aralıkta tutar.
func test_old_cards_draw_the_same_game() -> void:
	var grass := LowPoly.many(BoxMesh.new(), [Transform3D.IDENTITY], LowPoly.paint(), [Color.RED])
	check("tekrarlı parçanın rengi yok", grass.multimesh.use_colors)
	grass.free()
	for path in _shaders("res://visuals"):
		var code := FileAccess.get_file_as_string(path)
		if "hint_depth_texture" in code:
			check("%s derinliği ortak yoldan okumuyor" % path.get_file(), "depth.gdshaderinc" in code and "solid_at(" in code)

func _shaders(folder: String) -> PackedStringArray:
	var out := PackedStringArray()
	for name in ResourceLoader.list_directory(folder):
		if name.ends_with("/"):
			out.append_array(_shaders(folder.path_join(name.trim_suffix("/"))))
		elif name.ends_with(".gdshader"):
			out.append(folder.path_join(name))
	return out

func test_obstacles_wear_their_mood() -> void:
	var squad: Array[Obstacle] = []
	for i in 2:
		var soldier := Obstacle.new()
		soldier.member_id = 1050 + i
		soldier.add_to_group(&"obstacles")
		add_child(soldier)
		squad.append(soldier)
	EventBus.obstacle_state_changed.emit(5, &"soldiers", 1)
	for soldier in squad:
		equal("asker bakıyor", (soldier.get_child(0) as MoodSign).mood, MoodSign.Mood.CURIOUS)
	squad[0].unwound = true
	EventBus.obstacle_state_changed.emit(1050, &"soldiers", 3)
	EventBus.obstacle_state_changed.emit(5, &"soldiers", 2)
	equal("kurması biten", (squad[0].get_child(0) as MoodSign).mood, MoodSign.Mood.NONE)
	equal("öteki", (squad[1].get_child(0) as MoodSign).mood, MoodSign.Mood.ANGRY)
	EventBus.obstacle_state_changed.emit(5, &"geese", 0)
	equal("başka canlının durumu karıştı", (squad[1].get_child(0) as MoodSign).mood, MoodSign.Mood.ANGRY)
	equal("bilinmeyen durum", ObstacleMoods.mood_of(&"dragon", 9), MoodSign.Mood.NONE)
	for soldier in squad:
		soldier.free()

func test_blackout_leaves_only_the_fireplace() -> void:
	var spots: Array[Marker3D] = []
	for tag: StringName in [&"torch", &"chandelier", &"fireplace"]:
		var spot := Lamp.new()
		spot.tag = tag
		add_child(spot)
		spots.append(spot)
	var room := Node3D.new()
	add_child(room)
	var chandelier := LevelKit.create(&"props/chandelier")
	room.add_child(chandelier)
	(spots[1] as Lamp).model = chandelier
	var candles := chandelier.find_child(PieceLooks.FLAMES, true, false) as MeshInstance3D
	var layers := candles.layers
	atmosphere.dress_with(room, 1, spots, [])
	atmosphere.lights._process(0.01)
	var lamps := atmosphere.lights.lamps()
	var hearth := lamps[2].light_energy
	EventBus.power_changed.emit(false)
	atmosphere._process(0.1)
	check("ışık bir anda söndü", atmosphere.lights.power > 0.5)
	for i in 20:
		atmosphere._process(0.1)
	atmosphere.lights._process(0.0)
	near("meşale", lamps[0].light_energy, 0.0, 0.001)
	near("avize", lamps[1].light_energy, 0.0, 0.001)
	equal("avizenin mumları karanlıkta yanıyor", candles.layers, 0)
	near("şömine", lamps[2].light_energy, hearth, 0.01)
	EventBus.power_changed.emit(true)
	for i in 20:
		atmosphere._process(0.1)
	atmosphere.lights._process(0.0)
	check("ışık geri gelmedi", lamps[0].light_energy > 0.5)
	equal("avizenin mumları geri gelmedi", candles.layers, layers)
	EventBus.power_changed.emit(false)
	atmosphere._process(2.0)
	atmosphere.dress_with(room, 2, spots, [])
	equal("yeni şato karanlık başladı", atmosphere.lights.power, 1.0)
	equal("ortam karanlık kaldı", atmosphere.air.power, 1.0)

func test_ground_leaves_cellars_open() -> void:
	var cellar := Rect2(4, 4, 8, 8)
	for day: int in [1, 6]:
		atmosphere.dress_with(visuals, day, [], [])
		var outside := CastleSurroundings.new()
		add_child(outside)
		outside.setup(CastleThemes.for_day(day), AABB(Vector3(0, -4, 0), Vector3(24, 8, 20)), [cellar])
		var area := 0.0
		for part: MeshInstance3D in outside.find_children("*", "MeshInstance3D", false, false):
			var size := (part.mesh as PlaneMesh).size
			var piece := Rect2(Vector2(part.position.x, part.position.z) - size / 2.0, size)
			check("zemin mahzenin üstünü örtüyor", not piece.intersects(cellar))
			area += piece.get_area()
		near("delik mahzen kadar değil", area, (24.0 + 2.0 * CastleSurroundings.REACH) * (20.0 + 2.0 * CastleSurroundings.REACH) - cellar.get_area())
		outside.free()

## İki kat yüksek odanın üst yarısı meşalelere uzaktır; tavana yakın dolgu ışığı alır. Işık duvarın içine gelirse
## taşın üstünde kör edici bir leke yapar.
func test_tall_rooms_are_lit_up_high() -> void:
	var placed := 0
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var layout := castle.layout
		var spots := CastleAtmosphere.fill_spots(layout, [])
		placed += spots.size()
		# Eski kartların çizicisi fazlasını saymaz; hangisini saymadığı belli olmaz, yanındaki meşale sönük kalırdı.
		var lit := spots.size() + layout.points.filter(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.LIGHT).size()
		check("%d. şatoda %d ışık var, eski kart bu kadarını saymaz" % [day, lit], lit + 20 <= int(ProjectSettings.get_setting("rendering/limits/opengl/max_renderable_lights")))
		for spot in spots:
			var id := layout.room_at(spot)
			check("%d. şatoda dolgu ışığı %s şatonun dışında" % [day, spot], not id.is_empty())
			var tall := layout.rooms.filter(func(r: LevelLayout.Room) -> bool:
				var up := (spot.y - r.floor_y()) / r.height
				return r.height >= CastleAtmosphere.TALL_ROOM and not r.open_sky and up > 0.5 and up < 1.0 and r.rect.grow(1.5).has_point(Vector2(spot.x, spot.z)))
			check("%d. şatoda dolgu ışığı %s yüksek odanın üst yarısında değil" % [day, spot], not tall.is_empty())
			for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
				check("%d. şatoda dolgu ışığı %s duvara değiyor" % [day, spot], layout.room_at(spot + way * 0.9) == id)
			var lamp: Array[Vector3] = [spot]
			check("avizenin yanında dolgu ışığı", not CastleAtmosphere.fill_spots(layout, lamp).has(spot))
		castle.free()
	check("yüksek odalar karanlık", placed > 10)

func test_fill_lights_cast_no_shadow() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	atmosphere.dress_with(visuals, 1, [], [])
	atmosphere.lights.add_lamp(&"fill", Transform3D(Basis.IDENTITY, Vector3(0, 6, 0)))
	await frames(2)
	equal("ışık sayısı", atmosphere.lights.lamps().size(), 1)
	check("dolgu ışığı gölge düşürüyor", not atmosphere.lights.lamps()[0].shadow_enabled)

## Boy sınırı yok: hortum ve ok halkası yarım metrelik cüceye de 7 metrelik deve de uyar.
func test_hose_fits_dwarves_and_giants() -> void:
	near("normal boyda halka", HeightHose.ring_scale(Tuning.HEIGHT_BASE), 1.0)
	check("cücenin halkası daralmadı", HeightHose.ring_scale(0.5) < 1.0)
	check("devin halkası genişlemedi", HeightHose.ring_scale(7.25) > 2.0)
	var giant := Body.new()
	giant.body_height = 7.25
	add_child(giant)
	var dwarf := Body.new()
	dwarf.body_height = 0.5
	add_child(dwarf)
	dwarf.position = Vector3(2, 0, 0)
	var hose := HeightHose.between(dwarf, giant)
	add_child(hose)
	await frames(3)
	var rings := hose.find_children("*", "GPUParticles3D", true, false)
	equal("ok halkası sayısı", rings.size(), 2)
	var offsets: Array = rings.map(func(p: GPUParticles3D) -> float: return (p.process_material as ParticleProcessMaterial).emission_shape_offset.y)
	check("cücenin okları başının üstünde", offsets.min() < 0.5)
	check("devin okları ayak dibinde kaldı", offsets.max() > 1.0)

func test_height_hose_lives_with_the_flow() -> void:
	for id in [1, 2]:
		var body: PlayerBody = (load("res://player/player.tscn") as PackedScene).instantiate()
		body.peer_id = id
		add_child(body)
		body.position = Vector3(id * 1.5, 0, 0)
	EventBus.height_flow_started.emit(1, 2)
	equal("hortum sayısı", effects.hoses.size(), 1)
	var hose: HeightHose = effects.hoses[Vector2i(1, 2)]
	await frames(20)
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)
	equal("bırakınca kalan hortum", effects.hoses.size(), 0)
	await frames(90)
	check("hortum silinmedi", not is_instance_valid(hose))

## Kendi gözünden bakanın hortumu kemer gibi kalkmaz; uzun arkadaşına giderken gözünün önünden geçerdi.
func test_own_hose_stays_below_the_eye() -> void:
	var small := Body.new()
	small.body_height = 0.7
	add_child(small)
	var tall := Body.new()
	tall.body_height = 2.4
	add_child(tall)
	tall.position = Vector3(0, 0, -1.4)
	var hose := HeightHose.between(small, tall)
	add_child(hose)
	var arch := hose._middle(hose._end(small), hose._end(tall)).y
	var eye := Camera3D.new()
	small.add_child(eye)
	eye.position.y = 0.58
	eye.make_current()
	var from := hose._end(small)
	var middle := hose._middle(from, hose._end(tall))
	check("ucu gözünün dibinde", from.y < eye.position.y - 0.2)
	check("kemer gibi kalkıyor", middle.y < eye.position.y and middle.y < arch)
	eye.free()

## Veren ya da alan akış sürerken oyundan çıkabilir.
func test_hose_survives_a_leaving_player() -> void:
	var bodies: Array[Node3D] = []
	for i in 2:
		bodies.append(Node3D.new())
		add_child(bodies[i])
	var hose := HeightHose.between(bodies[0], bodies[1])
	effects.add_child(hose)
	await frames(5)
	bodies[1].free()
	await frames(90)
	check("hortum silinmedi", not is_instance_valid(hose))

func test_louder_steps_draw_bigger_rings() -> void:
	check("uzunun halkası küçük", NoiseRings.radius(Tuning.STEP_WALK * 1.8) > NoiseRings.radius(Tuning.STEP_WALK * 0.5))
	EventBus.noise_made.emit(Vector3.ZERO, Tuning.STEP_CROUCH, EventBus.NoiseKind.STEP, 1)
	equal("çömelen iz bırakıyor", _visible_rings(), 0)
	EventBus.noise_made.emit(Vector3.ZERO, Tuning.STEP_RUN, EventBus.NoiseKind.STEP, 1)
	equal("koşanın halkası", _visible_rings(), 1)
	await frames(60)
	equal("halka silinmedi", _visible_rings(), 0)

func _visible_rings() -> int:
	return effects.rings.get_children().filter(func(r: Node3D) -> bool: return r.visible).size()

func test_moods_follow_the_cat_and_the_owner() -> void:
	var cat := Cat.new()
	cat.add_to_group(&"cats")
	add_child(cat)
	var castle_owner := Node3D.new()
	castle_owner.add_to_group(&"castle_owner")
	add_child(castle_owner)
	for state: EventBus.CatState in EventBus.CatState.values():
		EventBus.cat_state_changed.emit(3, state)
		await frames(1)
	equal("süt içen kedi", (cat.get_child(0) as MoodSign).mood, MoodSign.Mood.HAPPY)
	equal("kedinin işaret sayısı", cat.get_child_count(), 1)
	for state: EventBus.OwnerState in EventBus.OwnerState.values():
		EventBus.owner_state_changed.emit(state)
		await frames(1)
	equal("sahibin işaret sayısı", castle_owner.find_children("*", "MoodSign", false, false).size(), 1)
	cat.free()
	EventBus.cat_state_changed.emit(3, EventBus.CatState.CHASING)
	check("silinen kedi hata vermedi", true)

## Yüksek raftaki eşya aşağıdan bakana sürekli parlar; rafın yeri değişince parıltı eşyayla gider.
func test_high_loot_glows_from_below() -> void:
	equal("göz hizasındaki eşyanın halesi", LootGlints.halo_strength(0.5), 0.0)
	equal("tepedeki eşyanın halesi", LootGlints.halo_strength(4.5), 1.0)
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.position = Vector3(0, 1.7, 0)
	var item := Node3D.new()
	item.add_to_group(LootGlints.GROUP)
	add_child(item)
	item.position = Vector3(0, 6.2, -4)
	var glints := effects.find_children("*", "LootGlints", true, false)[0] as LootGlints
	await process_frames()
	check("tepedeki eşya parlamıyor", glints.multimesh.visible_instance_count >= 1)
	item.position = Vector3(3, 5.0, -4)
	await process_frames()
	check("rafı değişen eşya parlamıyor", glints.multimesh.visible_instance_count >= 1)
	item.free()

func test_glints_only_on_visible_loot() -> void:
	var camera := Camera3D.new()
	add_child(camera)
	camera.make_current()
	var item := Node3D.new()
	item.add_to_group(LootGlints.GROUP)
	add_child(item)
	item.position = Vector3(0, 0, -3)
	var glints := effects.find_children("*", "LootGlints", true, false)[0] as LootGlints
	var seen := false
	for i in roundi((LootGlints.PAUSE.y + LootGlints.FLASH) * 60.0) + 10:
		await frames(1)
		seen = seen or glints.multimesh.visible_instance_count > 0
		if seen:
			break
	check("eşya hiç çakmadı", seen)
	item.hide()
	await process_frames()
	equal("gizli eşya çakıyor", glints.multimesh.visible_instance_count, 0)
	item.free()
	await process_frames()
	equal("silinen eşya çakıyor", glints.multimesh.visible_instance_count, 0)

## Eski ekran kartı çizicisi, toplanarak karışan yüzeyde ALPHA'yı yok sayabiliyor: ay huzmesi parlak bir kutu oluyordu.
func test_added_light_does_not_rely_on_alpha() -> void:
	var found := 0
	for path in ProjectFiles.find(["gdshader"]):
		var code := FileAccess.get_file_as_string(path)
		if "blend_add" in code:
			found += 1
			check("%s: parlaklığı ALPHA'ya yazıyor, `added` kullan" % path, not "ALPHA =" in code)
	check("toplanarak karışan yüzey bulundu", found > 0)
