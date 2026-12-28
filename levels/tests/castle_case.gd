class_name CastleCase
extends TestCase
## Her şatonun uyması gereken kurallar. Yeni şatoya `test_castles.gd` içinde bir satır yeter.

const K := LevelMarker.Kind
const ARM := 1.35               # eşyaya yatayda bu kadar yaklaşılabilmeli
const CLIMBABLE := 1.3          # bundan alçak mobilyanın üstüne çıkılabilir sayılır
const TALL_RADIUS := 0.38
const EASY_SHARE := 0.9         # boy istemeyen eşyalar, hedefin en çok bu kadarı

var level: Level

func open(path: String, day := 1) -> void:
	if level:
		level.free()
	level = (load(path) as PackedScene).instantiate()
	level.day = day
	add_child(level)
	await level.wait_navigation()
	await frames(1)

func check_castle(day: int) -> void:
	await open(CastleList.PATHS[day - 1], day)
	check("adı yok", not level.layout.title.is_empty())
	check_loot()
	check_value(day)
	check_obstacles(day)
	check_furniture()
	check_rooms()
	check_routes()
	check_tallest_player()

func check_loot() -> void:
	var space := level.get_world_3d().direct_space_state
	for m in level.markers(K.LOOT) + level.markers(K.TOOL):
		var name_ := "%s (%s)" % [m.tag, m.room]
		var ray := PhysicsRayQueryParameters3D.create(m.position, m.position + Vector3.DOWN * (LevelMarker.GRIP + 0.05))
		if not level.layout.is_hung(m.tag):
			check("%s bir yüzeyde durmuyor" % name_, not space.intersect_ray(ray).is_empty())
		check("%s en uzun oyuncuya bile yüksek" % name_, m.needed_height() <= Tuning.HEIGHT_MAX - 0.03)
		equal("%s odası" % name_, level.room_at(m.position), m.room)
		if m.needs_transfer():
			check("%s yanındaki mobilyadan alınabiliyor" % name_, _climb_distance(m) > ARM)

## Boy isteyen eşyaya, üstüne çıkılabilecek en yakın mobilyanın uzaklığı.
func _climb_distance(m: LevelMarker) -> float:
	var at := Vector2(m.position.x, m.position.z)
	var nearest := INF
	for p in level.layout.pieces:
		var box := p.box()
		var top := box.end.y - m.floor_y
		if p.room == m.room and not p.stacked and top >= 0.3 and top <= CLIMBABLE:
			nearest = minf(nearest, _distance(box, at))
	for s in level.layout.stairs:
		if s.room == m.room:
			nearest = minf(nearest, _distance(s.box(), at))
	return nearest

func _distance(box: AABB, at: Vector2) -> float:
	return at.distance_to(at.clamp(Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.end.z)))

func check_value(day: int) -> void:
	var low := 0
	var high := 0
	# Vitrindeki eşya boysuz ancak cam fırlatılarak kırılınca, yarı değerine alınır.
	var in_glass: Array = []
	for glass in level.tagged(K.HAZARD, &"glass"):
		in_glass.append_array(glass.settings["loot"])
	for m in level.markers(K.LOOT):
		if m.needs_transfer():
			high += m.value
		elif m.id in in_glass:
			low += roundi(m.value * CastleTuning.GLASS_BREAK_VALUE)
			high += m.value - roundi(m.value * CastleTuning.GLASS_BREAK_VALUE)
		else:
			low += m.value
	near("ganimet toplamı", low + high, Castles.loot_total(day), Castles.loot_total(day) * 0.05)
	check("gün boy aktarmadan bitiyor: %d / %d" % [low, DayRules.quota(day)], low <= DayRules.quota(day) * EASY_SHARE)
	print("%2d. %-22s %2d eşya, boy istemeyen %5d (hedefin %%%d'i), toplam %d" % [day, level.layout.title,
		level.markers(K.LOOT).size(), low, low * 100 / DayRules.quota(day), low + high])

## Planın istediği bütün engeller var, başkası yok; kolları tam yetişilecek yükseklikte.
func check_obstacles(day: int) -> void:
	var wanted := Castles.obstacles(day)
	for tag in wanted:
		check("%s engeli yok" % tag, not level.tagged(K.HAZARD, tag).is_empty())
	for m in level.markers(K.HAZARD):
		check("%s bu şatonun engeli değil" % m.tag, m.tag in wanted)
		equal("%s engelinin odası" % m.tag, level.room_at(m.position), m.room)
	for m in level.markers(K.SWITCH):
		near("%s kolunun yüksekliği" % m.tag, m.position.y - m.floor_y, CastleTuning.HIGH_REACH, 0.01)
		check("%s kolu mobilyadan tutuluyor" % m.tag, _climb_distance(m) > ARM)
		var target := level.markers(K.HAZARD)[m.settings["hazard"]]
		equal("kolun engeli", target.tag, m.tag)
	# Kilitli kapıların hepsi kapalıyken de her odaya yürünür ya da anahtarı ulaşılan bir odadadır.
	var open_rooms := _connected_rooms()
	for m in level.markers(K.DOOR):
		if m.settings.has("lock"):
			for id in m.room.split("|"):
				var key_reachable := level.tagged(K.TOOL, &"key").any(func(t: LevelMarker) -> bool: return t.room in open_rooms)
				check("%s kilidinin boysuz çözümü yok" % m.room, StringName(id) in open_rooms or key_reachable)

## Kilitsiz kapılardan ve merdivenlerden, boy değiştirmeden gidilebilen odalar.
func _connected_rooms() -> Array[StringName]:
	var layout := level.layout
	var links: Array[Array] = []
	for o in layout.openings:
		if not o.lock and o.edge not in [LevelLayout.Edge.CRAWL, LevelLayout.Edge.GAP]:
			links.append([o.a, o.b])
			links.append([o.b, o.a])
	for key in layout.edges:
		if layout.edges[key] == LevelLayout.Edge.OPEN:
			var sides := layout.edge_rooms(key)
			var cells := layout.edge_cells(key)
			for i in 2:
				if key not in layout.drops or layout.has_floor(key.x, cells[i].x, cells[i].y):
					links.append([sides[i].id, sides[1 - i].id])
	var found: Array[StringName] = [level.markers(K.PLAYER_SPAWN)[0].room]
	var grew := true
	while grew:
		grew = false
		for link in links:
			if link[0] in found and link[1] not in found:
				found.append(link[1])
				grew = true
	return found

## Mobilyalar iç içe değil, duvara gömülü değil, kapı önleri boş.
func check_furniture() -> void:
	var solid: Array[LevelLayout.Piece] = []
	for p in level.layout.pieces:
		if p.box().size.y > 0.12 and not p.stacked:
			solid.append(p)
	for i in solid.size():
		var box := solid[i].box().grow(-0.04)
		for j in range(i + 1, solid.size()):
			check("%s ile %s iç içe (%s)" % [solid[i].model, solid[j].model, solid[i].room], not box.intersects(solid[j].box().grow(-0.04)))
		for wall in level.layout.wall_boxes(solid[i].room):
			check("%s duvara gömülü (%s, %s)" % [solid[i].model, solid[i].room, solid[i].pos], not box.intersects(wall.grow(-0.04)))
		for s in level.layout.stairs:
			check("%s merdivende (%s)" % [solid[i].model, solid[i].room], not box.intersects(s.box()))
	for o in level.layout.openings:
		for free in o.clearance():
			for p in solid:
				check("%s, %s|%s geçişini kapatıyor" % [p.model, o.a, o.b], not free.intersects(p.box().grow(-0.04)))
			for m in level.markers(K.LOOT):
				check("%s, %s|%s geçişinde duruyor" % [m.tag, o.a, o.b], not free.has_point(m.position))

func check_rooms() -> void:
	for r in level.layout.rooms:
		check("%s tek çıkışlı" % r.title, _exits(r) >= (1 if r.dead_end else 2))
		if not r.open_sky and r.id != &"dungeon":
			check("%s içinde saklanacak yer yok" % r.title, level.markers(K.HIDE).any(func(m: LevelMarker) -> bool: return m.room == r.id))

## Kapılar, merdiven ağızları ve atlanan kırık korkuluklar.
func _exits(r: LevelLayout.Room) -> int:
	var n := 0
	for key in level.layout.edges:
		var edge := level.layout.edges[key]
		if r in level.layout.edge_rooms(key) and (edge in LevelLayout.PASSAGES or edge == LevelLayout.Edge.OPEN):
			n += 1
	return n

func check_routes() -> void:
	equal("başlangıç noktası sayısı", level.markers(K.PLAYER_SPAWN).size(), Tuning.MAX_PLAYERS)
	equal("sahibin yatağı", level.markers(K.OWNER_BED).size(), 1)
	equal("hücre", level.markers(K.CELL).size(), 1)
	check("araba alanı yok", level.layout.extraction.has_volume())
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	var bed := level.markers(K.OWNER_BED)[0].position
	for m in level.markers(K.LOOT) + level.markers(K.HIDE) + level.markers(K.TOOL) + level.markers(K.SWITCH):
		var tolerance := 1.75 if m.tag == &"bed" else ARM
		check("%s (%s) yanına gidilemiyor" % [m.tag, m.room], reaches(start, Vector3(m.position.x, m.floor_y, m.position.z), tolerance))
	for m in level.markers(K.PLAYER_SPAWN) + level.markers(K.PATROL) + level.markers(K.CELL):
		check("%s (%s) noktasına gidilemiyor" % [m.name, m.room], reaches(start, m.position, 0.3))
		check("sahip %s (%s) noktasına gidemiyor" % [m.name, m.room], reaches(bed, m.position, 0.3))
	for r in level.layout.rooms:
		if not r.open_sky and not r.dead_end:
			check("sahip %s odasına uğramıyor" % r.title, level.markers(K.PATROL).any(func(m: LevelMarker) -> bool: return m.room == r.id))

func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(level.get_world_3d().navigation_map, from, to, true)

## Yerden yürüyerek hedefe en fazla `tolerance` kadar yaklaşılabiliyor mu?
## Gezinme ağı kaba olduğu için yolun sonu yerden 45 cm kadar yukarıda çıkabilir.
func reaches(from: Vector3, to: Vector3, tolerance: float) -> bool:
	for i in 17:
		var side := Vector3.ZERO if i == 0 else Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0) * tolerance * 0.95
		var path := route(from, to + side)
		if path.is_empty():
			continue
		var end := path[-1]
		if absf(end.y - to.y) < 0.6 and Vector2(end.x - to.x, end.z - to.z).length() <= tolerance:
			return true
	return false

## En uzun oyuncu, sahibin gezdiği her odaya sıkışmadan varır: onun boyuna göre ayrı bir yol haritası çıkarılır.
func check_tallest_player() -> void:
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_active(map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_navigation_mesh(region, level.bake_navigation(TALL_RADIUS, Tuning.HEIGHT_MAX))
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.map_force_update(map)
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	for m in level.markers(K.PATROL):
		var path := NavigationServer3D.map_get_path(map, start, m.position, true)
		check("2,70 m oyuncu %s odasına varamıyor" % m.room, not path.is_empty() and path[-1].distance_to(m.position) < 0.8)
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
