class_name CastleCase
extends TestCase
## Her şatonun uyması gereken kurallar. Yeni şatoya `test_castles.gd` içinde bir satır yeter.

const K := LevelMarker.Kind
const ARM := 1.35               # eşyaya yatayda bu kadar yaklaşılabilmeli
const CLIMBABLE := 1.3          # bundan alçak mobilyanın üstüne çıkılabilir sayılır
const TALL_RADIUS := 0.38
const HIGH := 4.55              # beş kişilik ekipte üç arkadaşın boyunu isteyen eşya
const BURIED := 0.1             # kar yığını ve kazan gibi süslerin tabanı yere bu kadar girebilir
const DOOR_HEIGHT := 4.5        # bu boya kadar her yere çömelerek girilir; daha uzunu boyunu geri vermeden odadan çıkamaz

var level: Level

func open(path: String, day := 1, players := 2) -> void:
	if level:
		level.free()
	level = (load(path) as PackedScene).instantiate()
	level.day = day
	level.players = players
	add_child(level)
	await level.wait_navigation()
	await frames(1)

func check_castle(day: int) -> void:
	await open(CastleList.PATHS[day - 1], day)
	check("adı yok", not level.layout.title.is_empty())
	check_value(day)
	check_obstacles(day)
	check_treasures(day)
	check_safe(day)
	for players in range(1, Tuning.MAX_PLAYERS + 1):
		level.fit_players(players)
		await get_tree().physics_frame
		check_loot(players)
		check_furniture()
	check_rooms()
	check_routes()
	check_tallest_player()

## Bu kadar kişi her eşyaya yetişir; kalabalık ekibin eşyaları daha yukarıdadır.
func check_loot(players: int) -> void:
	var tallest := HeightRules.tallest_possible(players)
	var high := 0
	var space := level.get_world_3d().direct_space_state
	for m in level.markers(K.LOOT) + level.markers(K.TOOL) + level.markers(K.TREASURE):
		var name_ := "%s (%s)" % [m.tag, m.room]
		var ray := PhysicsRayQueryParameters3D.create(m.position, m.position + Vector3.DOWN * (LevelMarker.GRIP + 0.05))
		if not level.layout.is_hung(m.tag):
			check("%s bir yüzeyde durmuyor" % name_, not space.intersect_ray(ray).is_empty())
		check("%s %d kişiye yüksek: %.2f" % [name_, players, m.needed_height()], m.needed_height() <= tallest - 0.045)
		high += int(m.kind == K.LOOT and m.needed_height() > HIGH)
		if m.kind == K.TREASURE or m.tag == LevelLayout.SAFE_LOOT:
			near("%s %d kişide en yüksekteki eşyalarla aynı boyu ister" % [name_, players], m.needed_height(), Tuning.TOP_NEEDED_HEIGHT[players - 1], 0.01)
		equal("%s odası" % name_, level.room_at(m.position), m.room)
		if m.needs_transfer():
			check("%s yanındaki mobilyadan alınabiliyor" % name_, _climb_distance(m) > ARM)
			check("%s, %d kişide uzayan oyuncuya yer yok" % [name_, players], _fits_below(m))
			check("%s, %d kişide balkondan alınabiliyor" % [name_, players], _balcony_distance(m) > ARM + 0.15)
	if players == Tuning.MAX_PLAYERS:
		check("üç arkadaşın boyunu isteyen %d eşya var" % high, high >= 2)

## Eşyaya yetişecek boydaki oyuncu, uzanabileceği bir yerde dik durabiliyor mu?
func _fits_below(m: LevelMarker) -> bool:
	var body := CylinderShape3D.new()
	body.radius = TALL_RADIUS
	body.height = m.needed_height() - 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = BodyTuning.LAYER_WORLD
	for i in 16:
		var side := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 16.0) * (ARM - 0.1)
		query.transform.origin = Vector3(m.position.x, m.floor_y + 0.1 + body.height / 2.0, m.position.z) + side
		if level.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty():
			return true
	return false

## Eşyaya bir üst katın kenarından uzanan oyuncunun yatay uzaklığı; oradan yetişilmiyorsa INF.
func _balcony_distance(m: LevelMarker) -> float:
	var layout := level.layout
	var up := roundi(m.floor_y / LevelLayout.STOREY) + 1
	var nearest := INF
	if m.position.y < up * LevelLayout.STOREY + LevelLayout.FLOOR_TOP - InteractTuning.REACH_DOWN + 0.01:
		return INF
	for key in layout.edges:
		if key.x == up and layout.edges[key] in [LevelLayout.Edge.RAIL, LevelLayout.Edge.OPEN] and layout.room_by_id(m.room) in layout.edge_rooms(key):
			var half := Vector2(LevelLayout.CELL / 2.0, 0) if key.y == 0 else Vector2(0, LevelLayout.CELL / 2.0)
			var middle := layout.edge_position(key)
			var at := Vector2(m.position.x, m.position.z)
			var line := Vector2(middle.x, middle.z)
			nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line - half, line + half)))
	return nearest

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

func check_total(day: int) -> void:
	var total: int = level.markers(K.LOOT).reduce(func(sum: int, m: LevelMarker) -> int: return sum + m.value, 0)
	near("ganimet toplamı", total, Castles.loot_total(day), Castles.loot_total(day) * 0.05)

func check_value(day: int) -> void:
	check_total(day)
	var low := 0
	var high := 0
	for m in level.markers(K.LOOT):
		if m.needs_transfer():
			high += m.value
		else:
			low += m.value
	check("iki kişi boy aktarmadan kazanıyor: %d / %d" % [low, DayRules.quota(day)], low <= DayRules.quota(day) * CastleTuning.LOOT_EASY_MAX)
	level.fit_players(1)
	var alone := 0
	for m in level.markers(K.LOOT):
		alone += 0 if m.needs_transfer() else m.value
	check("tek kişinin yetiştikleri hedefinin iki katı değil: %d / %d" % [alone, DayRules.quota(day, 1)], alone >= DayRules.quota(day, 1) * 2)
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

## Sonraki şatoların kapısını açan özel eşyalar buradadır, hedefe sayılmaz.
func check_treasures(day: int) -> void:
	var here := HideoutCatalog.TREASURES.keys().filter(func(tag: StringName) -> bool: return HideoutCatalog.TREASURES[tag] == day)
	equal("özel eşyalar", level.markers(K.TREASURE).map(func(m: LevelMarker) -> StringName: return m.tag), here)
	for m in level.markers(K.TREASURE):
		equal("%s değeri" % m.tag, m.value, 0)

## Sahibin bir kasası vardır; içindeki külçenin noktası kasanınkiyle birdir. Kapağının açılacağı yerde bir şey durmaz.
func check_safe(day: int) -> void:
	var safes := level.markers(K.SAFE)
	equal("kasa sayısı", safes.size(), 1)
	for m in safes:
		var gold := level.markers(K.LOOT)[m.settings.loot]
		equal("kasanın içindeki", [gold.tag, gold.large, gold.room], [LevelLayout.SAFE_LOOT, true, m.room])
		near("külçenin yeri", gold.position.distance_to(m.position), 0.0, 0.03)
		near("kasanın payı", gold.value, Castles.loot_total(day) * CastleTuning.SAFE_SHARE, 5.0)
		equal("odası", level.room_at(m.position), m.room)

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
		var whole := LevelKit.bounds(p.model)
		var sunk := level.layout.room_by_id(p.room).floor_y() + LevelLayout.FLOOR_TOP - p.pos.y - whole.position.y
		check("%s yere gömülü (%s, %s)" % [p.model, p.room, p.pos], sunk <= whole.size.y * BURIED)
	for i in solid.size():
		var box := _core(solid[i].box())
		for j in range(i + 1, solid.size()):
			if not _meshed(solid[i], solid[j]):
				check("%s ile %s iç içe (%s)" % [solid[i].model, solid[j].model, solid[i].room], not box.intersects(_core(solid[j].box())))
		for wall in level.layout.wall_boxes(solid[i].room):
			check("%s duvara gömülü (%s, %s)" % [solid[i].model, solid[i].room, solid[i].pos], not box.intersects(wall.grow(-0.04)))
		for s in level.layout.stairs:
			check("%s merdivende (%s)" % [solid[i].model, solid[i].room], not box.intersects(s.box()))
	for o in level.layout.openings:
		if o.edge == LevelLayout.Edge.DOOR or o.edge == LevelLayout.Edge.CELL:
			var leaf := _open_leaf(o)
			for p in level.layout.pieces:
				check("%s|%s kapısı açılınca %s içine giriyor (%s)" % [o.a, o.b, p.model, p.room], not leaf.intersects(p.transform() * LevelKit.bounds(p.model)))
		for free in o.clearance():
			for p in solid:
				check("%s, %s|%s geçişini kapatıyor" % [p.model, o.a, o.b], not free.intersects(_core(p.box())))
			for m in level.markers(K.LOOT) + level.markers(K.TREASURE):
				check("%s, %s|%s geçişinde duruyor" % [m.tag, o.a, o.b], not free.has_point(m.position))
			for m: LevelMarker in level.markers(K.SWITCH) + level.markers(K.HAZARD) + level.markers(K.LOOT) + level.markers(K.TREASURE) + level.markers(K.SAFE):
				if m.kind != K.HAZARD or m.position.y - m.floor_y > 1.0:
					var foot := Vector3(m.position.x, m.floor_y + 1.0, m.position.z)
					check("%s, %s|%s geçişinin önünde asılı" % [m.tag, o.a, o.b], not free.grow(0.3).has_point(foot))

## Kutunun kenarlarından 4 cm içerisi: değen iki mobilya iç içe sayılmaz. İnce levhada payı kalınlığı kadar küçüktür.
func _core(box: AABB) -> AABB:
	return box.grow(-minf(0.04, box.get_shortest_axis_size() * 0.4))

## Sonuna kadar açılan kanadın durduğu yer. Kalınlığının yarısı menteşenin öte yanına taşar.
func _open_leaf(o: LevelLayout.Opening) -> AABB:
	var size := o.size()
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw)), o.pos + Vector3.UP * LevelLayout.FLOOR_TOP)
	return at * AABB(Vector3(-size.x / 2.0 - Door.THICKNESS, 0.05, LevelLayout.WALL), Vector3(Door.THICKNESS * 2.0, size.y - 0.1, size.x - LevelLayout.WALL))

## Yan yana asılı dişlilerin dişleri birbirine geçer.
func _meshed(a: LevelLayout.Piece, b: LevelLayout.Piece) -> bool:
	return a.model.begins_with("decor/gear") and b.model.begins_with("decor/gear")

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
	check("şoför kapısının önüne gidilemiyor", reaches(start, level.layout.driver_door + Vector3.RIGHT * 0.7, 0.5))
	var bed := level.markers(K.OWNER_BED)[0].position
	for m in level.markers(K.LOOT) + level.markers(K.TREASURE) + level.markers(K.HIDE) + level.markers(K.TOOL) + level.markers(K.SWITCH):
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

## Boyu DOOR_HEIGHT olan oyuncu, çömelerek, sahibin gezdiği her odaya sıkışmadan varır: onun boyuna göre ayrı bir yol haritası çıkarılır.
func check_tallest_player() -> void:
	var map := NavigationServer3D.map_create()
	NavigationServer3D.map_set_use_async_iterations(map, false)
	NavigationServer3D.map_set_active(map, true)
	var region := NavigationServer3D.region_create()
	NavigationServer3D.region_set_use_async_iterations(region, false)
	NavigationServer3D.region_set_navigation_mesh(region, level.bake_navigation(TALL_RADIUS, DOOR_HEIGHT * BodyTuning.CROUCH_RATIO))
	NavigationServer3D.region_set_map(region, map)
	NavigationServer3D.map_force_update(map)
	var start := level.markers(K.PLAYER_SPAWN)[0].position
	for m in level.markers(K.PATROL):
		var path := NavigationServer3D.map_get_path(map, start, m.position, true)
		check("%.1f m oyuncu %s odasına varamıyor" % [DOOR_HEIGHT, m.room], not path.is_empty() and path[-1].distance_to(m.position) < 0.8)
	NavigationServer3D.free_rid(region)
	NavigationServer3D.free_rid(map)
