extends TestCase
## Şatonun dışını denetler: mazgallar ve kuleler çatının üstünde kalır, avludaki otlar ve patikalar yolu kapatmaz.

const VISUALS := preload("res://visuals/visuals.tscn")

## Çakan şimşekleri yazan gök.
class NightAir extends CastleAir:
	var strikes: Array[Vector3] = []

	func strike(way: Vector3, crooked: float) -> void:
		strikes.append(way * (1.0 + crooked))
		super(way, crooked)

func _layout(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	return layout

## Her koşuda aynı yerlere bakılsın.
func _random() -> RandomNumberGenerator:
	var random := RandomNumberGenerator.new()
	random.seed = 1
	return random

## Noktanın çevresindeki karelerde o yükseklikte bir oda var mı? Avlu oda sayılmaz.
func _is_indoors(layout: LevelLayout, at: Vector3, reach: float) -> bool:
	for x: float in [-reach, reach]:
		for z: float in [-reach, reach]:
			if not CastleWalls.is_outdoors(layout.occupant(floori(at.y / LevelLayout.STOREY), floori((at.x + x) / LevelLayout.CELL), floori((at.z + z) / LevelLayout.CELL))):
				return true
	return false

func test_battlements_stand_on_the_roofs() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var standing := CastleSkyline.towers(layout)
		var teeth := CastleSkyline.battlements(layout, standing)
		check("%d. şatoda mazgal az: %d" % [day, teeth.size()], teeth.size() >= 60)
		var seen: Dictionary[Vector3i, bool] = {}
		for tooth in teeth:
			var foot := tooth.origin
			var spot := Vector3i((foot * 10.0).round())
			check("%d. şatoda iki diş üst üste: %s" % [day, foot], not seen.has(spot))
			seen[spot] = true
			check("%d. şatoda diş duvar tepesinde değil: %s" % [day, foot], is_zero_approx(fposmod(foot.y, LevelLayout.STOREY)) and foot.y > 0.0)
			check("%d. şatoda diş odanın içinde: %s" % [day, foot], not _is_indoors(layout, foot + Vector3.UP * 0.1, 0.2))
			check("%d. şatoda diş kulenin içinde: %s" % [day, foot], not standing.any(func(t: CastleSkyline.Tower) -> bool: return t.at.distance_to(foot) < 0.5))

func test_towers_stay_out_of_rooms() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var standing := CastleSkyline.towers(layout)
		equal("%d. şatoda tek büyük kule olmalı" % day, standing.filter(func(t: CastleSkyline.Tower) -> bool: return t.kind == CastleSkyline.Kind.KEEP).size(), 1)
		check("%d. şatoda kule az: %d" % [day, standing.size()], standing.size() >= 5)
		for tower in standing:
			var reach := 2.7 if tower.kind == CastleSkyline.Kind.KEEP else 1.5
			check("%d. şatoda kule odanın içinde: %s" % [day, tower.at], not _is_indoors(layout, tower.at + Vector3.UP * 0.1, reach))
			for other in standing:
				check("%d. şatoda iki kule iç içe" % day, other == tower or Vector2(other.at.x - tower.at.x, other.at.z - tower.at.z).length() >= CastleSkyline.APART)
			for quarter in tower.brackets:
				var way := Vector3(1, 0, 1).rotated(Vector3.UP, -PI / 2.0 * quarter)
				check("%d. şatoda konsol odanın köşesine giriyor: %s" % [day, tower.at], not _is_indoors(layout, tower.at + way + Vector3.DOWN, 0.2))

func test_chimneys_stand_over_the_fires() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var spots := CastleSkyline.chimneys(layout, CastleSkyline.towers(layout))
		check("%d. şatonun bacası yok" % day, not spots.is_empty())
		for spot in spots:
			check("%d. şatoda baca odanın içinde: %s" % [day, spot], not _is_indoors(layout, spot + Vector3.UP * (CastleSkyline.ROOF + 0.1), 0.3))

func test_tower_windows_wake_with_the_owner() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	var atmosphere: CastleAtmosphere = visuals.get_node(^"Atmosphere")
	var castle: Level = (load(CastleList.scene_for_day(1)) as PackedScene).instantiate()
	add_child(castle)
	atmosphere.dress(castle, 1)
	near("Uyuyan pencerede ışık var", atmosphere.skyline._asleep.emission_energy_multiplier, 0.0, 0.001)
	check("Bekçi pencereleri sönük", atmosphere.skyline._awake.emission_energy_multiplier > 1.0)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.CHASING)
	atmosphere._process(5.0)
	near("Sahip uyanınca pencereler yanmadı", atmosphere.skyline._asleep.emission_energy_multiplier, CastleSkyline.GLOW, 0.001)
	EventBus.owner_state_changed.emit(EventBus.OwnerState.SLEEPING)
	atmosphere.undress()
	check("Şato kalkınca kuleler kalkmadı", atmosphere.skyline == null)

## Patika kapıda başlar, kamyonetin kasasının dibinde biter.
func test_paths_lead_to_the_van() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var load_area := layout.extraction.grow(0.5)
		var arrived := 0
		for yard in YardMeadow.yards(layout):
			for road in YardMeadow.paths(layout, yard):
				var from := Vector3(road[0].x, 1.0, road[0].z)
				var door_near := layout.openings.any(func(o: LevelLayout.Opening) -> bool: return Vector2(o.pos.x - from.x, o.pos.z - from.z).length() < 0.6)
				check("%d. şatoda patika kapıda başlamıyor: %s" % [day, from], door_near)
				arrived += int(load_area.has_point(Vector3(road[-1].x, 1.0, road[-1].z)))
		check("%d. şatoda kamyonete patika yok" % day, arrived >= 1)

func test_growth_leaves_the_way_clear() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var random := _random()
		for yard in YardMeadow.yards(layout):
			var roads := YardMeadow.paths(layout, yard)
			var grown := YardMeadow.tufts(layout, yard, roads, random) + YardMeadow.flowers(layout, yard, roads, random)
			check("%d. şatoda %s çorak: %d" % [day, yard.id, grown.size()], grown.size() >= 20)
			check("%d. şatoda %s çok kalabalık: %d" % [day, yard.id, grown.size()], grown.size() < 900)
			for one in grown:
				var at := one.origin
				equal("%d. şatoda ot avlunun dışında: %s" % [day, at], layout.room_at(at), yard.id)
				check("%d. şatoda ot yükleme yerinde: %s" % [day, at], not layout.extraction.has_point(at + Vector3.UP))

## Haritada her patikanın ortası toprak, kapısının uzağı çimdir; kamyonete giden yol kesilmez.
func test_trails_are_drawn_where_the_paths_go() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var trails := TrailMap.of(layout)
		check("%d. şatonun haritası iki kez çizildi" % day, trails == TrailMap.of(layout))
		var broken := ""
		var clear := 0
		for yard in YardMeadow.yards(layout):
			if yard.floor_model != LevelLayout.GRASS:
				continue
			var roads := YardMeadow.paths(layout, yard)
			for road in roads:
				for point in road:
					if trails.depth(Vector2(point.x, point.z)) < point.y / 2.0 - 0.3:
						broken = "%s %s" % [yard.id, point]
			for cell in yard.cells:
				var at := (Vector2(cell) + Vector2.ONE * 0.5) * LevelLayout.CELL
				var far := roads.all(func(road: PackedVector3Array) -> bool:
					return Array(road).all(func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_to(at) > 2.0))
				# Çiçek tarhının altı da topraktır.
				far = far and FlowerBeds.places(layout).all(func(bed: Transform3D) -> bool: return Vector2(bed.origin.x, bed.origin.z).distance_to(at) > FlowerBeds.RADIUS + TrailMap.REACH)
				if far:
					clear += 1
					near("%d. şatoda patikadan uzakta toprak: %s" % [day, at], trails.depth(at), -TrailMap.REACH, 0.01)
		check("%d. şatoda patika kesik: %s" % [day, broken], broken == "")
		check("%d. şatoda çim kalmamış" % day, clear > 3 or day == 7)

## Patikaların buluştuğu yer kenarından geniş bir açıklıktır.
func test_paths_meet_in_a_clearing() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for yard in YardMeadow.yards(layout):
			for road in YardMeadow.paths(layout, yard):
				if yard.floor_model == LevelLayout.GRASS and road[0].y > YardMeadow.PATH * 0.9:
					near("%d. şatoda %s açıklığı dar" % [day, yard.id], TrailMap.of(layout).depth(Vector2(road[-1].x, road[-1].z)), TrailMap.REACH, 0.01)

## Basamak taşları patikada, duvara, eşyaya ve birbirine değmeden durur; yükleme yerine girmez, geniş yolda bir sağa bir sola düşer.
func test_stepping_stones_follow_the_paths() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var lawn := YardMeadow.yards(layout).any(func(r: LevelLayout.Room) -> bool: return r.floor_model == LevelLayout.GRASS)
		equal("%d. şatonun çimi ile taşları tutmuyor" % day, CastleThemes.for_day(day).steps.is_empty(), not lawn)
		var spots := SteppingStones.places(layout)
		if not lawn:
			equal("%d. şatoda çimsiz yere taş konmuş" % day, spots.size(), 0)
			continue
		check("%d. şatoda taş az: %d" % [day, spots.size()], spots.size() >= 25)
		check("%d. şatoda taş çok: %d" % [day, spots.size()], spots.size() <= 300)
		var loading := Rect2(layout.extraction.position.x, layout.extraction.position.z, layout.extraction.size.x, layout.extraction.size.z)
		for i in spots.size():
			var at := Vector2(spots[i].origin.x, spots[i].origin.z)
			var size := spots[i].basis.x.length()
			var reach := SteppingStones.REACH * size
			check("%d. şatoda taş patikadan taşıyor: %s" % [day, at], TrailMap.of(layout).depth(at) > reach - 0.13)
			check("%d. şatoda taş yükleme yerinde: %s" % [day, at], not loading.grow(reach * 0.8).has_point(at))
			check("%d. şatoda taş yan yatmış: %s" % [day, at], spots[i].basis.y.normalized().y > 0.999)
			for k in i:
				var other := spots[k]
				if Vector2(other.origin.x, other.origin.z).distance_to(at) < 0.5 * (size + other.basis.x.length()) / 2.0:
					check("%d. şatoda taşlar üst üste: %s" % [day, at], false)

## Taşın üstü ayağın bastığı yerdedir; kabartması ayak izinden alçak kalır. Her çeşidi kullanılır.
func test_stepping_stones_sink_nobody() -> void:
	for day: int in [Castles.HIDEOUT] + range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		for key in theme.steps:
			var box := LowPoly.model(StringName("decor/%s" % key)).get_aabb()
			check("%s yere batık" % key, YardMeadow.GROUND + box.end.y > LevelLayout.FLOOR_TOP - 0.005)
			check("%s yüksek: %.3f" % [key, box.end.y], YardMeadow.GROUND + box.end.y < LevelLayout.FLOOR_TOP + Footprints.OVER_FLOOR - 0.003)
			check("%s havada duruyor" % key, box.position.y < 0.0)
			check("%s çok büyük: %s" % [key, box.size], maxf(box.size.x, box.size.z) < 0.62)
	var layout := _layout(8)
	var stones := SteppingStones.new()
	add_child(stones)
	stones.setup(layout, CastleThemes.for_day(8))
	var used: Dictionary[Mesh, int] = {}
	for patch: MultiMeshInstance3D in stones.get_children():
		used[patch.multimesh.mesh] = used.get(patch.multimesh.mesh, 0) + patch.multimesh.instance_count
	equal("taşın her çeşidi yolda değil", used.size(), CastleThemes.for_day(8).steps.size())
	equal("yola konmayan taş var", used.values().reduce(func(a: int, b: int) -> int: return a + b), SteppingStones.places(layout).size())
	stones.queue_free()

## Kısa çim her çimenli karede biter, uzakta ve düşük kalitede çizilmez, gölge düşürmez.
func test_turf_covers_every_lawn() -> void:
	for day in [1, 7, 9]:
		var layout := _layout(day)
		var lawns := 0
		for room in layout.rooms:
			if room.floor_model == LevelLayout.GRASS:
				lawns += room.cells.filter(func(c: Vector2i) -> bool: return layout.has_floor(room.level, c.x, c.y)).size()
		var turf := Turf.new()
		add_child(turf)
		turf.setup(layout, CastleThemes.for_day(day))
		equal("%d. şatoda çimsiz kare var" % day, turf.get_child_count(), lawns)
		turf._process(0.0)
		for patch: MultiMeshInstance3D in turf.get_children():
			check("çim uzaktan da çiziliyor", patch.visibility_range_end > 0.0 and patch.visibility_range_end < 25.0)
			equal("çim gölge düşürüyor", patch.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		turf.queue_free()
	equal("düşük kalitede çim var", Turf.REACH[CastleAtmosphere.Quality.LOW], 0.0)

## Yolun şeridi yukarı bakar, noktaların üstünden geçer.
func test_road_strip_faces_up() -> void:
	var points := PackedVector3Array([Vector3(0, 4, 0), Vector3(1, 4, 5), Vector3(4, 4, 9)])
	var faces := MeadowMesh.road(points).get_faces()
	equal("yolun üçgenleri", faces.size() / 3, 4)
	for i in range(0, faces.size(), 3):
		# Godot'da ön yüz saat yönündedir.
		check("yol aşağı bakıyor", (faces[i + 2] - faces[i]).cross(faces[i + 1] - faces[i]).y > 0.0)
	var box := MeadowMesh.road(points).get_aabb()
	near("yolun eni", box.position.x, -2.0, 0.5)
	for point in MeadowMesh.road(points, func(at: Vector2) -> float: return at.y * 0.2).get_faces():
		near("yol yamacı izlemiyor", point.y, point.z * 0.2, 0.001)

func test_every_castle_has_its_own_bloom() -> void:
	for kind: CastleTheme.Bloom in CastleTheme.Bloom.values():
		var mesh := MeadowMesh.bloom(kind)
		check("%d. tür çiçek boş" % kind, mesh.get_surface_count() == 1 and mesh.surface_get_array_len(0) > 0)
		check("%d. tür çiçek ağır: %d" % [kind, mesh.surface_get_array_len(0)], mesh.surface_get_array_len(0) < 200)
	for day in range(1, Castles.count() + 1):
		check("%d. şatonun çiçek rengi yok" % day, not CastleThemes.for_day(day).petals.is_empty())

## Uçanlar odalardan geçmez, bakanlar içeri girmez, ateş böcekleri avluda kalır.
func test_night_creatures_stay_outdoors() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var random := _random()
		if theme.flyer != CastleTheme.Flyer.NONE:
			var flock := NightLife.FLOCKS[theme.flyer]
			var roost := NightLife.roost(layout)
			var lowest: float = roost.y + flock.height.x - flock.jitter * 1.35
			for room in layout.rooms:
				var reach := Vector2(roost.x, roost.z).clamp(room.rect.position, room.rect.end).distance_to(Vector2(roost.x, roost.z))
				check("%d. şatoda uçanlar odadan geçiyor: %s" % [day, room.id], room.open_sky or reach > flock.radius.y + flock.jitter or room.floor_y() + LevelLayout.CEILING < lowest)
		var spots := NightLife.eyes(layout, random)
		check("%d. şatoda bakan yok ya da çok: %d" % [day, spots.size()], spots.size() in range(1, NightLife.EYES + 1))
		for i in spots.size():
			check("%d. şatoda bakan içeride: %s" % [day, spots[i]], not _is_indoors(layout, spots[i], 0.0))
			# Çalının tepesindekiler avludadır, onlar alçaktır.
			check("%d. şatoda bakan avlunun üstünde havada: %s" % [day, spots[i]], spots[i].y < 2.0 and _in_hedge(layout, spots[i]) or not NightLife.is_over_yard(layout, spots[i]))
			for j in i:
				check("%d. şatoda iki bakan yan yana" % day, spots[i].distance_to(spots[j]) >= NightLife.EYES_APART)
		var yards := YardMeadow.yards(layout)
		for fly in NightLife.fireflies(layout, random):
			check("%d. şatoda ateş böceği avluda değil: %s" % [day, fly], yards.any(func(yard: LevelLayout.Room) -> bool: return yard.rect.has_point(Vector2(fly.x, fly.z))))

func _in_hedge(layout: LevelLayout, at: Vector3) -> bool:
	return layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return "hedge" in String(p.model) and p.box().grow(0.2).has_point(at))

## Uçanların iki kanadı eştir, bütün sürü hafiftir; bükülen eklem kanadın içindedir.
func test_flyers_are_whole_and_light() -> void:
	for kind: CastleTheme.Flyer in NightLife.FLOCKS:
		var mesh := FlyerMesh.build(kind, Color("8090a0"))
		var box := mesh.get_aabb()
		var flock := NightLife.FLOCKS[kind]
		check("%d. uçanın kanatları eş değil: %s" % [kind, box], absf(box.position.x + box.end.x) < 0.03)
		check("%d. uçanın eklemi kanadın dışında" % kind, flock.elbow < box.end.x * 0.8)
		var triangles: int = mesh.get_faces().size() / 3 * flock.count
		check("%d. sürü ağır: %d üçgen" % [kind, triangles], triangles < 4500)
	check("civciv ağır", FlyerMesh.chick().get_faces().size() / 3 < 260)

## Bakanın gözleri kırpılınca kapandığı yüksekliktedir; sinince kulağının ucu bile eşiğin altında kalır.
func test_peepers_blink_and_hide() -> void:
	const DUCK := 1.0
	for kind: CastleTheme.Peeper in CastleTheme.Peeper.values():
		var mesh := PeeperMesh.build(kind)
		var box := mesh.get_aabb()
		check("%d. bakan eşiğin üstünde kalıyor: %.2f" % [kind, box.end.y], box.end.y - DUCK < -0.3)
		check("%d. bakan ağır: %d üçgen" % [kind, mesh.get_faces().size() / 3], mesh.get_faces().size() / 3 < 800)
		var data := mesh.surface_get_arrays(0)
		var eyes := AABB()
		for i: int in data[Mesh.ARRAY_VERTEX].size():
			if absf(data[Mesh.ARRAY_COLOR][i].a - PeeperMesh.EYE) < 0.02:
				eyes = AABB(data[Mesh.ARRAY_VERTEX][i], Vector3.ZERO) if eyes == AABB() else eyes.expand(data[Mesh.ARRAY_VERTEX][i])
		check("%d. bakanın gözü yok" % kind, eyes.size.y > 0.05)
		check("%d. bakanın gözü yanlış yükseklikte kapanıyor: %s" % [kind, eyes], absf(eyes.get_center().y - PeeperMesh.eye_level(kind)) < 0.02)

## Su yağmurlu şatonun avlusunda, bir de denizin bastığı mahzende birikir (`test_sea_cellar.gd`); duvarın, eşyanın ve
## kamyonetin altına girmez.
func test_puddles_gather_only_in_the_rain() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var puddles := Puddles.new()
		add_child(puddles)
		puddles.setup(layout, theme)
		var rainy := theme.weather == CastleTheme.Weather.DRIZZLE
		if not Puddles.flooded(layout).is_empty():
			puddles.free()
			continue
		check("%d. şatoda birikinti sayısı: %d" % [day, puddles._spots.size()], puddles._spots.size() > 8 if rainy else puddles._spots.is_empty())
		equal("%d. şatoda yere çarpan damlalar" % day, not puddles.find_children("*", "GPUParticles3D", true, false).is_empty(), rainy)
		for spot in puddles._spots:
			var at := spot.origin
			var yard := layout.room_by_id(layout.room_at(at))
			check("birikinti avluda değil: %s" % at, yard != null and yard.open_sky)
			check("birikinti duvara veya eşyaya biniyor: %s" % at, YardMeadow.is_free(layout, yard, Vector2(at.x, at.z), [], 0.3))
			check("birikintinin ortası kuru: %s" % at, puddles.is_wet(at))
			check("birikintinin dışı ıslak: %s" % at, not puddles.is_wet(at + spot.basis.x * 0.45))
		puddles.free()

## Her şatonun avlusunda kendi çörteni vardır; duvarın yüzündedir, altı boştur, kapıya, sancağa ve üst katın sütununa gelmez.
func test_gargoyles_lean_out_over_the_yards() -> void:
	var seen: Array[StringName] = []
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		check("%d. şatonun çörteni yok ya da başkasınınki" % day, theme.gargoyle != &"" and theme.gargoyle not in seen)
		seen.append(theme.gargoyle)
		var layout := _layout(day)
		var spots := Gargoyles.places(layout)
		check("%d. şatoda çörten sayısı: %d" % [day, spots.size()], spots.size() >= 3 and spots.size() <= 26)
		var taken := WallHangings.in_use(layout)
		for i in spots.size():
			var spot := spots[i]
			var under := Gargoyles.landing(spot)
			var yard := layout.room_by_id(layout.room_at(under))
			check("%d. şatoda çörten avluya bakmıyor: %s" % [day, spot.origin], yard != null and yard.open_sky)
			check("%d. şatoda çörtenin altı dolu: %s" % [day, spot.origin], YardMeadow.is_free(layout, yard, Vector2(under.x, under.z), [], 0.3))
			check("%d. şatoda çörten duvarda değil: %s" % [day, spot.origin], layout.room_at(spot * Vector3(0.0, -1.0, -LevelLayout.WALL * 2.0)) != yard.id)
			check("%d. şatoda çörten sancağa veya kapıya biniyor: %s" % [day, spot.origin], not taken.any((spot * Gargoyles.REACH).intersects))
			for k in i:
				check("%d. şatoda çörtenler dip dibe: %s" % [day, spot.origin], spots[k].origin.distance_to(spot.origin) >= Gargoyles.APART)
			for key in layout.edges:
				if key.x == 1 and layout.edges[key] != LevelLayout.Edge.OPEN:
					var middle := spot.affine_inverse() * layout.edge_position(key)
					# Duvarla bir hizada olan parça çörtenin arkasında kalır; ona dik duran üstüne biner.
					var across := absf((spot.basis.inverse() * (Vector3.RIGHT if key.y == 0 else Vector3.BACK)).z) > 0.5
					check("%d. şatoda çörten üst katın duvarına biniyor: %s" % [day, spot.origin], not (across and absf(middle.x) < 0.5 and absf(middle.z) < LevelLayout.CELL * 0.6 + LevelLayout.WALL))

## Modeller ayrılan yere sığar; dev dibine sokulunca gözüne girmesin diye çizilmezler. Su yalnızca yağmurda akar, altında birikir.
func test_gargoyles_fit_and_spout_only_in_the_rain() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var box := LowPoly.model(StringName("decor/%s" % theme.gargoyle)).get_aabb()
		check("%s ayrılan yere sığmıyor: %s" % [theme.gargoyle, box], box.position.z > -LevelLayout.WALL and Gargoyles.REACH.grow(0.01).encloses(box.intersection(AABB(Vector3(-9.0, -9.0, -0.10), Vector3.ONE * 18.0))))
		check("%s duvardan kopuk" % theme.gargoyle, box.position.z < 0.0)
		var layout := _layout(day)
		var gargoyles := Gargoyles.new()
		add_child(gargoyles)
		gargoyles.setup(layout, theme)
		var shown := gargoyles.find_children("*", "MeshInstance3D", true, false)
		var rainy := theme.weather == CastleTheme.Weather.DRIZZLE
		var spots := Gargoyles.places(layout)
		equal("%d. şatoda dökülen su" % day, shown.size() - spots.size(), spots.size() if rainy else 0)
		var reach := maxf(Gargoyles.REACH.size.x / 2.0, Gargoyles.REACH.size.z)
		for one: MeshInstance3D in shown.slice(0, spots.size()):
			check("%d. şatoda çörten göze girer" % day, one.visibility_range_begin > reach)
		if rainy:
			var puddles := Puddles.new()
			add_child(puddles)
			puddles.setup(layout, theme)
			for spot in spots:
				check("dökülen suyun altı kuru: %s" % Gargoyles.landing(spot), puddles.is_wet(Gargoyles.landing(spot)))
			puddles.free()
		gargoyles.free()

## Her makine aynı yıldızı aynı saniyede, göğün aynı yerinde görür. Kapalı gökte ve gün ağarırken kaymaz.
func test_everyone_sees_the_same_shooting_star() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var skies: Array[ShootingStars] = [ShootingStars.new(), ShootingStars.new()]
		for sky in skies:
			add_child(sky)
			sky.setup(_layout(day), theme)
		var seen := 0
		for left in range(int(Tuning.HEIST_TIME), -1, -1):
			EventBus.heist_time_changed.emit(left)
			equal("%d. gün, %d. saniye: yalnızca bir oyuncu gördü" % [day, left], skies[0].visible, skies[1].visible)
			if skies[0].visible:
				seen += 1
				check("%d. gün: yıldız iki oyuncuda ayrı yerde" % day, skies[0].transform.is_equal_approx(skies[1].transform))
				var along := skies[0].basis.x * ShootingStars.SIZE.x / 2.0
				check("%d. gün: yıldız yukarı gidiyor" % day, along.y < 0.0)
				check("%d. gün: yıldız yere iniyor: %s" % [day, skies[0].position + along], (skies[0].position + along).y > 20.0)
				check("%d. gün: gün ağarırken kaydı" % day, left >= CastleAtmosphere.DAWN_TIME / 2.0)
			for sky in skies:
				sky.hide()
		if not ShootingStars.are_over(theme):
			equal("%d. gün: kapalı gökte kayan yıldız" % day, seen, 0)
		else:
			var night := (Tuning.HEIST_TIME - CastleAtmosphere.DAWN_TIME / 2.0) / ShootingStars.EVERY
			check("%d. gün: kayan yıldız sayısı %d" % [day, seen], absf(seen - night) <= 1.0)
		for sky in skies:
			sky.free()

func test_a_shooting_star_burns_out() -> void:
	var star := ShootingStars.new()
	add_child(star)
	check("yıldız kaymadan görünüyor", not star.visible)
	star.fly(0.6, 0.0, -0.4)
	check("yıldız görünmedi", star.visible)
	await get_tree().create_timer(ShootingStars.SECONDS + 0.2).timeout
	check("yıldız gökte kaldı", not star.visible)

## Her makine aynı şimşeği aynı saniyede, göğün aynı yerinde görür; gök her birinin ardından bir kez gürler.
func test_everyone_sees_the_same_lightning() -> void:
	var rumbles := [0]
	var hear := func(cue: StringName, _at: Vector3) -> void: rumbles[0] += int(cue == FarLightning.THUNDER)
	EventBus.sound_requested.connect(hear)
	var struck := 0
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var skies: Array[NightAir] = [NightAir.new(), NightAir.new()]
		var storms: Array[FarLightning] = [FarLightning.new(), FarLightning.new()]
		for i in 2:
			add_child(skies[i])
			skies[i].use_theme(theme)
			storms[i].air = skies[i]
			add_child(storms[i])
			storms[i].setup(null, theme)
		for left in range(int(Tuning.HEIST_TIME), -1, -1):
			EventBus.heist_time_changed.emit(left)
			equal("%d. gün, %d. saniye: şimşek iki oyuncuda ayrı" % [day, left], skies[0].strikes, skies[1].strikes)
			if left < SkyMoment.LAST:
				check("%d. gün: gün ağarırken şimşek çaktı" % day, skies[0].strikes.size() == struck or not theme.storm)
			else:
				struck = skies[0].strikes.size()
		var night := (Tuning.HEIST_TIME - SkyMoment.LAST) / FarLightning.EVERY if theme.storm else 0.0
		check("%d. gün: şimşek sayısı %d" % [day, struck], absf(struck - night) <= 1.0)
		var moon := skies[0].moon.global_basis.z
		for way in skies[0].strikes:
			var up := rad_to_deg(way.angle_to(Vector3(way.x, 0.0, way.z)))
			check("%d. gün: şimşek çok alçak veya yüksek: %s" % [day, up], up > FarLightning.HEIGHT.x - 0.1 and up < FarLightning.HEIGHT.y + 0.1)
			var aside := rad_to_deg(absf(Vector2(way.x, way.z).angle_to(Vector2(moon.x, moon.z))))
			check("%d. gün: şimşek ayın önünde: %s" % [day, aside], aside > FarLightning.OFF_MOON - 0.1)
		if theme.storm:
			await get_tree().create_timer(FarLightning.LATE.y + 0.2).timeout
		equal("%d. gün: gök gürültüsü" % day, rumbles[0], struck * 2)
		rumbles[0] = 0
		for i in 2:
			storms[i].free()
			skies[i].free()
	EventBus.sound_requested.disconnect(hear)

## Işık iki yumuşak vuruşla yükselir, sonra gece eski karanlığına döner.
func test_a_strike_lights_the_night_and_passes() -> void:
	var air := CastleAir.new()
	add_child(air)
	air.use_theme(CastleThemes.for_day(4))
	var before := [air.moon.light_energy, air.moon.light_color, air.environment.ambient_light_energy]
	air.strike(Vector3(0.0, 0.6, 0.8), 0.3)
	var brightest := 0.0
	var rises := 0
	var rising := false
	while brightest == 0.0 or air.flash > 0.0:
		var last := air.flash
		await process_frames()
		brightest = maxf(brightest, air.moon.light_energy)
		if air.flash > last and not rising:
			rises += 1
		rising = air.flash > last
	check("avlu aydınlanmadı", brightest > before[0] * 1.5)
	equal("ışığın yükselişi", rises, 2)
	equal("gece eski haline dönmedi", [air.moon.light_energy, air.moon.light_color, air.environment.ambient_light_energy], before)

func test_watchers_know_where_the_players_are() -> void:
	var player := Node3D.new()
	player.add_to_group(&"players")
	add_child(player)
	player.position = Vector3(3, 0, 4)
	var feet := YardMeadow.feet(get_tree())
	equal("boş yerler de dolu olmalı", feet.size(), YardMeadow.FEET)
	near("oyuncunun yeri", Vector3(feet[0].x, feet[0].y, feet[0].z).distance_to(player.position), 0.0, 0.01)
	check("boş yer sahnenin içinde", feet[1].y < -50.0)

## Duvarların dışındaki orman şatosunundur: yaprağı onun renginde, boyalı parçası (kar, şeker, mantar) kendi renginde kalır.
## Yüzlercesi dizilir, hafif olmalıdır; yamaçtaki boyu `CastleHill.TREE_TALL` sayılır.
func test_every_castle_has_its_own_forest() -> void:
	for day: int in [Castles.HIDEOUT] + range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var tree := CastleSurroundings.tree(theme)
		check("%d. şatonun orman ağacı ağır: %d üçgen" % [day, tree.get_faces().size() / 3], tree.get_faces().size() / 3 <= 900)
		check("%d. şatonun orman ağacı %.2f m" % [day, tree.get_aabb().end.y], absf(tree.get_aabb().end.y - CastleHill.TREE_TALL) < 0.15)
		var dyed := 0
		for surface in tree.get_surface_count():
			var paint := tree.surface_get_material(surface) as ShaderMaterial
			if paint:
				dyed += 1
				equal("%d. şatonun ormanı hangi renk" % day, paint.get_shader_parameter(&"grass"), CastlePaint.leaf(theme))
			else:
				equal("%d. şatonun ormanında boyasız parça" % day, tree.surface_get_material(surface).resource_name, "treasure")
		check("%d. şatonun ormanı kendi renginde değil" % day, dyed > 0 or String(theme.forest) in ["tree_far_candy", "tree_far_shroom"])
		if theme.outside == CastleTheme.Outside.SEA:
			continue
		var outside := CastleSurroundings.new()
		add_child(outside)
		outside.setup(theme, AABB(Vector3(0, -4, 0), Vector3(60, 8, 60)))
		var woods := outside.find_children("*", "MultiMeshInstance3D", false, false)
		equal("%d. şatoda dikilen ağaç" % day, woods.reduce(func(sum: int, part: MultiMeshInstance3D) -> int: return sum + part.multimesh.instance_count, 0), CastleSurroundings.TREES)
		check("%d. şatonun ormanında başka ağaç var" % day, woods.all(func(part: MultiMeshInstance3D) -> bool: return part.multimesh.mesh.get_aabb().is_equal_approx(tree.get_aabb())))
		outside.free()
