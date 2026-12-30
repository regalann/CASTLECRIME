extends TestCase
## Kendi saati olan engellerin görüntüsü: çan sallanır, gong titrer, ördek suyla yükselir, bulut rüzgârdan önce nefes alır.

const VISUALS := preload("res://visuals/visuals.tscn")

class Hazard extends Marker3D:
	var tag: StringName
	var id := 7
	var zone := AABB(Vector3.ZERO, Vector3(18, 3, 8))
	var settings := {}

var atmosphere: CastleAtmosphere
var stage: Node3D

func before_each() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")
	stage = Node3D.new()
	add_child(stage)

func _model(path: String) -> Node3D:
	var model: Node3D = (load("res://assets/%s.glb" % path) as PackedScene).instantiate()
	stage.add_child(model)
	return model

func _part(model: Node3D, part: String) -> Node3D:
	return model.find_child(part, true, false)

## Modeli tanıyan süsleri kurar.
func _enliven() -> LivingPieces:
	var pieces := LivingPieces.new()
	pieces.zones = atmosphere.zones
	add_child(pieces)
	pieces.setup(stage, atmosphere.lights)
	return pieces

## Çalarken en çok kaç radyan döndüğü.
func _reach(part: Node3D, count: int) -> float:
	var most := 0.0
	for i in count:
		await frames(1)
		most = maxf(most, absf(part.rotation.x))
	return most

func test_the_bell_and_the_gong_move_only_while_they_ring() -> void:
	for look: Array in [["obstacles/bell_great", "bell", RingingPiece.BELL_SWING], ["obstacles/gong_stand", "gong", RingingPiece.GONG_SWING]]:
		var model := _model(look[0])
		var part := _part(model, look[1])
		var pieces := _enliven()
		equal("%s çalmadan kıpırdıyor" % look[1], await _reach(part, 5), 0.0)
		var bodies := part.find_children("*", "CollisionObject3D", true, false)
		check("%s: çarpışması yok" % look[1], not bodies.is_empty() or look[1] == "gong")
		var before := bodies.map(func(b: Node3D) -> Transform3D: return b.global_transform)
		EventBus.castle_cycle_changed.emit(&"wind", true)
		equal("%s rüzgârla kıpırdıyor" % look[1], await _reach(part, 5), 0.0)
		EventBus.castle_cycle_changed.emit(RingingPiece.TAG, true)
		var most: float = await _reach(part, 100)
		check("%s çalarken yerinde duruyor (%.3f)" % [look[1], most], most > float(look[2]) * 0.6)
		check("%s fazla savruluyor (%.3f)" % [look[1], most], most <= float(look[2]) + 0.001)
		check("%s sallanırken çarpışması da oynuyor" % look[1], bodies.map(func(b: Node3D) -> Transform3D: return b.global_transform) == before)
		for mesh: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false) + ([part] if part is MeshInstance3D else []):
			equal("%s kıpırdarken gölge düşürüyor" % look[1], mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		EventBus.castle_cycle_changed.emit(RingingPiece.TAG, false)
		(pieces.get_child(0) as RingingPiece)._process(RingingPiece.REST + 1.0)
		equal("%s susunca durmuyor" % look[1], await _reach(part, 5), 0.0)
		pieces.free()
		model.free()

func test_the_clapper_meets_the_bell_as_the_sound_strikes() -> void:
	var model := _model("obstacles/bell_great")
	_enliven()
	var clapper := _part(model, "clapper")
	EventBus.castle_cycle_changed.emit(RingingPiece.TAG, true)
	await frames(roundi(RingingPiece.STRIKE * 60.0))
	check("vuruş anında tokmak çana varmıyor (%.2f)" % clapper.rotation.x, clapper.rotation.x < -RingingPiece.CLAPPER_SWING * 0.9)
	await frames(roundi(RingingPiece.STRIKE * 60.0))
	check("ikinci vuruş öteki yana değil (%.2f)" % clapper.rotation.x, clapper.rotation.x > RingingPiece.CLAPPER_SWING * 0.9)

func test_the_duck_floats_on_the_tide() -> void:
	var model := _model("obstacles/tide_gauge")
	var duck := _part(model, "marker")
	atmosphere.dress_with(stage, 6, [], [])
	var tide := Hazard.new()
	tide.tag = &"tide"
	add_child(tide)
	atmosphere.add_hazards([tide])
	_enliven()
	await frames(3)
	near("kuruyken ördek yerde değil", duck.position.y, LivingPieces.FLOAT_LOW)
	EventBus.castle_cycle_changed.emit(&"tide", true)
	await frames(60)
	near("ördek suyun yüzünde değil", duck.position.y, atmosphere.zones.waters[0].global_position.y, 0.05)
	await frames(roundi(TideWater.RISE_TIME * 60.0))
	near("su yükselince ördek mavi çizgide değil", duck.position.y, CastleTuning.TIDE_DEPTH, 0.03)
	EventBus.castle_cycle_changed.emit(&"tide", false)
	await frames(roundi(TideWater.RISE_TIME * 60.0) + 10)
	near("su çekilince ördek inmiyor", duck.position.y, LivingPieces.FLOAT_LOW)

func test_the_cloud_breathes_in_before_the_wind() -> void:
	atmosphere.dress_with(stage, 7, [], [])
	var wind := Hazard.new()
	wind.tag = &"wind"
	add_child(wind)
	atmosphere.add_hazards([wind])
	var clouds := atmosphere.zones.clouds
	equal("18 m'lik köprüde bulut", clouds.size(), 2)
	for cloud in clouds:
		check("bulut rüzgârın geldiği yanda değil: %s" % cloud.global_position, cloud.global_position.z < wind.zone.position.z - 1.0)
		check("bulut rüzgârın gittiği yana bakmıyor", cloud.global_basis.z.is_equal_approx(Vector3.BACK))
		check("bulutun altından geçilmiyor", cloud.global_position.y - 0.45 > 2.2)
	var one := clouds[0]
	EventBus.castle_cycle_changed.emit(&"wind", false)
	one.set_process(false)
	var calm := CastleTuning.WIND_PERIOD - CastleTuning.WIND_TIME
	_live(one, calm - WindCloud.INHALE - 0.2)
	equal("bulut erken nefes alıyor", one.breath, 0.0)
	_live(one, WindCloud.INHALE)
	check("rüzgârdan hemen önce yanakları şişmiyor", one.breath > 0.9 and _part(one, "cheeks").scale.x > 1.2)
	EventBus.castle_cycle_changed.emit(&"wind", true)
	_live(one, 1.0)
	equal("rüzgâr eserken üflemiyor", one.blow, 1.0)
	check("üflerken ağzı açılmıyor", _part(one, "mouth").scale.x > 1.1)
	EventBus.castle_cycle_changed.emit(&"wind", false)
	_live(one, 1.0)
	equal("rüzgâr dinince üflemeye devam ediyor", one.blow, 0.0)
	_live(one, calm + WindCloud.TIRED + 1.0)
	equal("rüzgâr gelmeyince nefesini tutup kalıyor", one.breath, 0.0)

func _live(cloud: WindCloud, seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		cloud._process(1.0 / 60.0)

## Sesi çıkan her engelin kendisi de görünür; süsler sallandığı yere sarkmaz.
func test_every_alarm_is_seen_in_its_castle() -> void:
	var seen := 0
	for day in range(1, Castles.count() + 1):
		var tags := Castles.obstacles(day)
		if not (&"clock_gong" in tags or &"tide" in tags):
			continue
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		atmosphere.dress(castle, day)
		for tag: StringName in [&"clock_gong", &"tide"]:
			if tag not in tags:
				continue
			var looks: Array = ["bell_great", "gong_stand"] if tag == &"clock_gong" else ["tide_gauge"]
			var models := castle.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n.scene_file_path.get_file().get_basename() in looks)
			equal("%d. şatoda %s modeli" % [day, tag], models.size(), 1)
			for model: Node3D in models:
				seen += 1
				var box := _box(model)
				if tag == &"clock_gong":
					box = box.merge(AABB(box.get_center() - Vector3(0.9, 0.6, 0.9), Vector3(1.8, 1.2, 1.8)))
				for part: GeometryInstance3D in atmosphere.find_children("*", "GeometryInstance3D", true, false):
					var other := part.global_transform * part.get_aabb()
					var loose := part is GPUParticles3D or part is MultiMeshInstance3D or part.get_parent() is MoonShafts or other.size.length() > 4.0
					if not loose and other.has_volume():
						check("%d. şatoda %s içinden süs geçiyor: %s %s" % [day, model.name, part.get_parent().get_script().get_global_name() if part.get_parent().get_script() else part.name, other], not box.intersects(other))
		atmosphere.undress()
		await frames(1)
		castle.free()
	equal("görünen çan, gong ve cetvel", seen, 3)

func _box(model: Node3D) -> AABB:
	var out := AABB(model.global_position, Vector3.ZERO)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		out = out.merge(mesh.global_transform * mesh.get_aabb())
	return out
