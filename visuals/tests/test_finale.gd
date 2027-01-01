extends TestCase
## Yoldaki ve soygunun sonundaki sahneler: hangisi ne zaman açılır, film ne zaman biter, kim nerede durur.

const VISUALS := preload("res://visuals/visuals.tscn")
const PLAYER := preload("res://player/player.tscn")
const TICK := 1.0 / 60.0
const TALL := Tuning.HEIGHT_MAX
const SHORT := Tuning.HEIGHT_MIN
const CREWS: Array[Array] = [[1.85], [SHORT, TALL], [1.85, 1.2, 2.4, 0.8, 1.6], [2.6, 2.6, 2.6, 2.6, 2.6], [TALL, TALL, TALL, TALL, TALL], [SHORT, SHORT, SHORT, SHORT, SHORT]]
const HAND := 0.2      # m, bilekten parmak ucuna
const EYE := Vector3(0.075, 0.25, 0.162)   # m, normal boyda baş kemiğinden göze
const EYE_HALF := 0.04 # m, gözün ortasından akına
const BEAT := 0.05     # sn
const WIDE := 0.83     # 16:9 ekranın yarı eni, 1 m ötede (m); kamera açısı 50 derece
const CAPTION := 0.18  # ekranın payı; yoldaki sahnenin altında yazı durur

var finale: Finale
var _cues: Array[StringName] = []

func before_each() -> void:
	_cues.clear()
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	finale = visuals.get_node(^"Finale")

func after_each() -> void:
	finale.close()

func _crew(heights: Array, late: Array[int] = []) -> Array[FinaleStage.Actor]:
	var out: Array[FinaleStage.Actor] = []
	for i in heights.size():
		out.append(FinaleStage.Actor.make(i, i, heights[i], i in late))
	return out

func _open(stage: FinaleStage, day: int, crew: Array[FinaleStage.Actor]) -> void:
	add_child(stage)
	stage.cue.connect(_cues.append)
	stage.setup(finale._layout(day), CastleThemes.for_day(day), crew)

func _ride(day: int, crew: Array[FinaleStage.Actor], grand := false) -> Getaway:
	var ride := Getaway.new()
	ride.grand = grand
	_open(ride, day, crew)
	return ride

## Sahneyi bu ana kadar oynatır; her adımda `each` çağrılır.
func _play(stage: FinaleStage, until: float, each := Callable()) -> void:
	while stage._clock < until:
		stage._physics_process(TICK)
		stage._process(TICK)
		if each:
			each.call()

# ---- Perde --------------------------------------------------------------------------

func test_each_ending_opens_its_own_stage() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 3)
	check("kazanınca kaçış açılmadı", finale.stage is Getaway and not (finale.stage as Getaway).grand)
	EventBus.phase_changed.emit(EventBus.Phase.GAME_OVER, 4)
	check("kaybedince zindan açılmadı", finale.stage is Dungeon)
	check("sahne görünmüyor", finale.visible)
	await process_frames()
	check("şato sahnenin arkasında boşuna çiziliyor", get_viewport().disable_3d)
	EventBus.phase_changed.emit(EventBus.Phase.VICTORY, 10)
	check("son şatodan sonra zafer açılmadı", finale.stage is Getaway and (finale.stage as Getaway).grand)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 1)
	check("yeni soygunda sahne kapanmadı", finale.stage == null and not finale.visible)
	check("yeni soygunda şato çizilmiyor", not get_viewport().disable_3d)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	EventBus.session_ended.emit(&"")
	check("odadan çıkınca sahne kapanmadı", finale.stage == null)
	equal("kapalı sahnenin kalan süresi", finale.seconds_left(), 0.0)

func test_the_film_ends_or_is_skipped() -> void:
	for phase: EventBus.Phase in [EventBus.Phase.RESULTS, EventBus.Phase.GAME_OVER, EventBus.Phase.VICTORY]:
		EventBus.phase_changed.emit(phase, 10)
		var whole := finale.seconds_left()
		check("film çok kısa veya çok uzun: %s" % whole, whole > 4.0 and whole < 10.5)
		_play(finale.stage, 1.0)
		near("film ilerlemiyor", finale.seconds_left(), whole - 1.0, 0.05)
		_cues.clear()
		finale.stage.cue.connect(_cues.append)
		finale.skip()
		equal("geçilen filmin kalanı", finale.seconds_left(), 0.0)
		check("film geçilince sahne kapandı", finale.visible)
		_play(finale.stage, finale.stage._clock + TICK * 3.0)
		check("geçilen anların sesi sonradan çıktı: %s" % [_cues], _cues.all(func(what: StringName) -> bool: return what == &"firework"))
		var at := finale.stage.time
		_play(finale.stage, at + 1.0)
		check("film bitince sahne durdu", finale.stage.time > at + 0.9)
		finale.skip()
		near("ikinci tuş sahneyi oynattı", finale.stage.time, at + 1.0, 0.05)

func test_a_quality_change_reaches_the_playing_film() -> void:
	var atmosphere := finale._atmosphere()
	atmosphere.choose_quality(CastleAtmosphere.Quality.HIGH)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	equal("film oyunun kalitesiyle açılmadı", finale._port.scaling_3d_scale, CastleAtmosphere.SHARPNESS[CastleAtmosphere.Quality.HIGH])
	atmosphere.choose_quality(CastleAtmosphere.Quality.LOW)
	equal("film sürerken inen keskinlik ona geçmedi", finale._port.scaling_3d_scale, CastleAtmosphere.SHARPNESS[CastleAtmosphere.Quality.LOW])
	equal("kenar yumuşatması geçmedi", finale._port.msaa_3d, CastleAtmosphere.MSAA[CastleAtmosphere.Quality.LOW])
	near("uzaktakilerin sadeleşmesi geçmedi", finale._port.mesh_lod_threshold, CastleAtmosphere.LOD_PIXELS[CastleAtmosphere.Quality.LOW], 0.01)
	near("ay gölgesinin uzaklığı geçmedi", finale.stage.air.moon.directional_shadow_max_distance, CastleAtmosphere.MOON_REACH[CastleAtmosphere.Quality.LOW], 0.01)
	atmosphere.choose_quality(CastleAtmosphere.Quality.MEDIUM)

func test_only_those_left_behind_run() -> void:
	var van := VanBody.new()
	add_child(van)
	var bodies: Array[PlayerBody] = []
	for i in 3:
		bodies.append(PLAYER.instantiate())
		bodies[i].peer_id = i + 1
		add_child(bodies[i])
		bodies[i].global_position = Vector3(Finale.VAN_REACH * [0.5, 0.6, 1.5][i], 0.0, 0.0)
	EventBus.player_caught.emit(2)
	var late := func(a: FinaleStage.Actor) -> bool: return a.late
	equal("kamyonetin yanındaki, hücredeki, uzaktaki geç kaldı mı", finale._crew(van).map(late), [false, true, true])
	bodies[0].global_position.x = Finale.VAN_REACH * 3.0
	equal("hepsi uzaktayken kamyoneti süren yok", finale._crew(van).map(late), [true, false, true])

func test_everyone_wears_the_chosen_hat_in_the_films() -> void:
	var before := Net.players
	Net.players = {1: NetPlayer.new(1, "Ada", 0, false, 3), 2: NetPlayer.new(2, "Can", 1)}
	for peer_id: int in Net.players:
		var body: PlayerBody = PLAYER.instantiate()
		body.peer_id = peer_id
		add_child(body)
	var crew := finale._crew(null)
	Net.players = before
	for stage: FinaleStage in [Getaway.new(), Dungeon.new()]:
		_open(stage, 2, crew)
		var riders := stage.find_children("*", "VanRider", true, false)
		equal("sahnedeki hırsız sayısı", riders.size(), 2)
		for rider: VanRider in riders:
			var ada := rider.color == ThiefView.COLORS[0]
			equal("seçtiği şapka, seçmediyse sırasınınki", rider.hat, ThiefView.HATS[3 if ada else 1])
			check("şapka başında değil", rider._hat_node and rider._hat_node.scene_file_path.contains(rider.hat))

func test_every_sound_exists() -> void:
	for what in Finale.SOUNDS:
		check("böyle bir ses yok: %s" % Finale.SOUNDS[what], SoundBank.CUES.has(Finale.SOUNDS[what]))

# ---- Kaçış --------------------------------------------------------------------------

func test_the_van_breaks_out_of_every_castle() -> void:
	for day in range(1, Castles.count() + 1):
		var heights: Array = CREWS[day % CREWS.size()]
		var ride := _ride(day, _crew(heights, [0]))
		var castle := CastleThemes.for_day(day).id
		equal("%s: ekipten eksik var" % castle, ride._van.riders.size() + ride._late.size() + ride._giants.size(), heights.size())
		check("%s: kamyonetin önündeki duvar bulunmadı" % castle, ride._castle.gap_from < ride._x - 1.5 and ride._castle.gap_to > ride._x + 1.5)
		check("%s: yol duvarın dibinden başlamıyor" % castle, absf(ride._road.position.z - ride._gate) < 0.5)
		equal("%s: kovalayan başka şatonun sahibi" % castle, ride._chasers[0].view.castle, castle)
		_play(ride, 0.7)
		equal("%s: duvar erken yıkıldı" % castle, _cues, [&"drive"] as Array[StringName])
		_play(ride, 1.8)
		equal("%s: duvar yıkılmadı" % castle, _cues, [&"drive", &"crash"] as Array[StringName])
		check("%s: kamyonet duvarı geçemedi" % castle, ride._van.position.z > ride._gate + Getaway.NOSE)
		_cues.clear()
		ride.free()

## Filmin şatosunda duvar şatonun taşıdır; penceresinin demiri kendi rengindedir.
func test_window_irons_keep_their_own_paint() -> void:
	var stone := ShaderMaterial.new()
	var wall := DistantCastle.mesh_in(LevelKit.create(&"structure/wall_archedwindow_gated"))
	var painted := DistantCastle.painted(wall, stone)
	var irons := 0
	for i in wall.get_surface_count():
		var iron := wall.surface_get_material(i).resource_name in CastlePaint.KEEP
		irons += int(iron)
		equal("%d. yüzün boyası" % i, painted.surface_get_material(i), wall.surface_get_material(i) if iron else stone)
	equal("pencerenin demiri", irons, 1)

## Duvarın meşaleleri deliğin, flamaları meşalelerin üstüne gelmez.
func test_the_wall_is_dressed_beside_the_hole() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var layout := finale._layout(day)
		var x := layout.extraction.get_center().x
		var castle := DistantCastle.new()
		add_child(castle)
		castle.setup(layout, theme, x)
		equal("%d. şatonun meşaleleri" % day, castle.torches.size(), 2)
		await process_frames(2)
		for lamp: OmniLight3D in castle.find_children("*", "OmniLight3D", true, false):
			check("%d. gün: filmin duvarındaki alev gölge düşürüyor" % day, not lamp.shadow_enabled)
		var torch := LevelKit.bounds(StringName("props/torch_%s" % theme.door))
		for lit: Node3D in castle.find_children("*", "Node3D", false, false).filter(func(n: Node) -> bool: return PieceLooks.name_of(n) == PieceLooks.TORCH):
			equal("%d. gün: filmin meşalesi şatonunki değil" % day, (lit.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh, LowPoly.model(StringName("props/torch_%s" % theme.door)))
		var hole := BrokenWall.hole([1.85, 1.2, 2.4, 0.9])
		for spot in castle.torches:
			for corner in 8:
				var at := spot * torch.get_endpoint(corner)
				check("%d. gün: meşale deliğin içinde" % day, not Geometry2D.is_point_in_polygon(Vector2(at.x - x, at.y), hole))
			for flag in castle.flags:
				check("%d. gün: flama meşalenin üstünde" % day, not (flag * LevelKit.bounds(StringName("props/%s" % theme.banner))).intersects(spot * torch))
		castle.free()

func test_the_owner_eats_the_pillow_and_stays_behind() -> void:
	var ride := _ride(2, _crew([1.85, 1.2]))
	var closest := [INF]
	_play(ride, Getaway.HIT, func() -> void: closest[0] = minf(closest[0], ride._van.position.z - ride._chasers[0].position.z))
	check("sahip kamyonetin içinden geçti: %s" % closest[0], closest[0] > 3.2)
	check("sahip hiç yaklaşmadı: %s" % closest[0], closest[0] < 7.5)
	_play(ride, ride.length() + 4.0)
	equal("yağmurlu gecedeki sahnenin anları", _cues, [&"drive", &"crash", &"throw", &"hit", &"thunder"] as Array[StringName])
	check("yastığı yiyen sahip düşmedi", ride._chasers[0].dazed)
	check("düşen sahip kamyonetin peşinde", ride._van.position.z - ride._chasers[0].position.z > 30.0)

func test_the_road_never_ends() -> void:
	for day: int in [1, 6]:
		var ride := _ride(day, _crew([1.85]))
		for minute in 3:
			ride._now += 600.0
			_play(ride, ride._clock + 0.1)
			var spans: Array = ride._road._parts.map(func(p: Node3D) -> float: return p.global_position.z - ride._van.position.z)
			check("kamyonetin arkasında yol yok", spans.min() < -GetawayRoad.PART)
			check("kamyonetin önünde yol yok", spans.max() > GetawayRoad.PART * 3.0)
		ride.free()

func test_everyone_finds_a_place_on_the_van() -> void:
	for heights: Array in CREWS:
		var ride := _ride(1, _crew(heights))
		var tall: Array = ride._van.riders.map(func(r: VanRider) -> float: return r.tall)
		var standing := ride._van.riders.filter(func(r: VanRider) -> bool: return r.standing)
		equal("ayakta duranlar", standing.size(), int(ride._van.riders.size() > GetawayVan.SEATS.size()))
		check("dev kamyonetin tepesinde", tall.is_empty() or tall.max() <= GetawayVan.GIANT)
		check("ayakta duran en kısaları değil", standing.is_empty() or standing[0].tall == tall.min())
		for i in ride._van.riders.size():
			for k in i:
				var gap: float = (ride._van.riders[i].get_parent() as Node3D).position.distance_to((ride._van.riders[k].get_parent() as Node3D).position)
				check("iki kişi üst üste oturuyor", gap > 0.7)
		ride.free()

## Tekerlekler gidilen yol kadar, dördü de öne doğru döner.
func test_the_wheels_roll_with_the_road() -> void:
	var van := GetawayVan.new()
	add_child(van)
	van.build()
	equal("tekerlek sayısı", van.wheels.size(), 4)
	van.roll(GetawayVan.WHEEL * PI / 2.0)
	for wheel in van.wheels:
		check("%s öne dönmüyor: %s" % [wheel.position, wheel.basis.y], wheel.basis.y.z > 0.99)
		near("tekerlek yere değmiyor", wheel.position.y, GetawayVan.WHEEL, 0.01)

func test_the_hole_fits_the_van_and_its_riders() -> void:
	for heights: Array in CREWS:
		var typed: Array[float] = []
		typed.assign(heights.filter(func(tall: float) -> bool: return tall <= GetawayVan.GIANT))
		var hole := BrokenWall.hole(typed)
		check("delik tek parça değil", not Geometry2D.triangulate_polygon(hole).is_empty())
		for corner: Vector2 in [Vector2(-0.95, 0.3), Vector2(0.95, 0.3), Vector2(-0.95, 2.2), Vector2(0.95, 2.2)]:
			check("kamyonet deliğe sığmıyor", Geometry2D.is_point_in_polygon(corner, hole))
		for point in hole:
			check("delik duvarın tepesini aşıyor: %s" % point.y, point.y <= BrokenWall.HIGHEST + 0.4)

# ---- Yol ----------------------------------------------------------------------------

func test_the_drive_lasts_until_the_heist() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 4)
	await process_frames(1)
	check("yola çıkınca sahne açılmadı", finale.stage is NightDrive and finale.visible)
	check("yoldayken üs de çiziliyor", get_viewport().disable_3d)
	check("donacak ilk kare perdenin arkasında", not finale._iris.visible)
	var world: Node = load("res://gameplay/main/world.tscn").instantiate()
	var ui: CanvasLayer = load("res://ui/ui_root.tscn").instantiate()
	check("yol, oyunun kapalı perdesinin arkasında", finale.layer > (world.get_node(^"Curtain") as CanvasLayer).layer)
	check("yol, yazının önünde", finale.layer < ui.layer)
	world.free()
	ui.free()
	equal("yolun süresi", finale.seconds_left(), 0.0)
	EventBus.castle_ready.emit(4)
	for i in CastleLoader.WARM_UP_FRAMES:
		await get_tree().process_frame
		check("şato yolun arkasında çizilmiyor: %d. kare" % i, finale.stage is NightDrive and not get_viewport().disable_3d)
	await process_frames(3)
	check("hazırlanan şato hâlâ çiziliyor", get_viewport().disable_3d)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, 4)
	check("soygun başlayınca yol kapanmadı", finale.stage == null and not finale.visible and not get_viewport().disable_3d)

func test_the_drive_does_not_outlive_the_trip() -> void:
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 2)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await process_frames(2)
	check("üsse dönülünce yol açıldı", finale.stage == null)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 2)
	EventBus.session_ended.emit(&"")
	await process_frames(2)
	check("odadan çıkınca yol açıldı", finale.stage == null)
	EventBus.phase_changed.emit(EventBus.Phase.TRAVEL, 2)
	await process_frames(1)
	EventBus.session_ended.emit(&"")
	check("odadan çıkınca yol kapanmadı", finale.stage == null)

## Yavaş bilgisayarda ekranda ilk kare donar: herkes ve yazının yeri daha o karede tamam olmalı.
func test_the_drive_shows_everyone_above_the_caption() -> void:
	for day in range(1, Castles.count() + 1):
		var heights: Array = CREWS[day % CREWS.size()]
		var drive := NightDrive.new()
		_open(drive, day, _crew(heights))
		equal("%d. gün: yoldaki ekip" % day, drive._van.riders.size() + drive._giants.size(), heights.size())
		equal("%d. gün: iskele" % day, drive._road is GetawayPier, CastleThemes.for_day(day).outside == CastleTheme.Outside.SEA)
		for rider in drive._van.riders:
			var gap: float = rider.global_position.z - (drive._van.position.z + (rider.get_parent() as Node3D).position.z)
			check("%d. gün: ilk karede yerinde değil: %s m" % [day, gap], absf(gap) < 0.6)
		for giant in drive._giants:
			near("%d. gün: dev ilk karede koşmuyor" % day, giant.view.motion.velocity.z, NightDrive.SPEED, 2.0)
		_check_frame(drive, "%d. gün, ilk kare" % day)
		for second in 4:
			_play(drive, drive._clock + 1.0)
			_check_frame(drive, "%d. gün, %d. saniye" % [day, second + 1])
		check("%d. gün: kamyonet durdu" % day, drive._van.position.z > NightDrive.START + NightDrive.SPEED * 3.5)
		equal("%d. gün: kamyonetin sesi" % day, _cues, [&"drive"] as Array[StringName])
		_cues.clear()
		drive.free()

func _check_frame(drive: NightDrive, when: String) -> void:
	var heads: Dictionary[VanRider, Vector3] = {}
	for rider in drive._van.riders:
		var seat: Node3D = rider.get_parent()
		heads[rider] = rider.mount.global_transform * (seat.position + Vector3.UP * rider.tall * (0.95 if rider.standing else 0.45))
	for giant in drive._giants:
		heads[giant.view] = giant.global_position + Vector3.UP * giant.view.tall * 0.95
	for view in heads:
		var at := _on_screen(drive.camera, heads[view])
		check("%s: %.1f m boyundakinin başı çerçevenin dışında: %s" % [when, view.tall, at], absf(at.x) < 0.95 and at.y < 0.95)
		for other in heads:
			if view != other and view.mount and other.mount:
				check("%s: tepedekiler birbirinin önünü kapatıyor: %s, %s" % [when, at, _on_screen(drive.camera, heads[other])], absf(at.x - _on_screen(drive.camera, heads[other]).x) > 0.05)
	for corner: Vector3 in [Vector3(-0.9, 0.0, 1.6), Vector3(-0.9, 0.0, -1.4), Vector3(0.0, 0.6, 2.6)]:
		var low := _on_screen(drive.camera, drive._van.position + corner)
		check("%s: kamyonet yazının altında: %s" % [when, low], absf(low.x) < 0.95 and low.y > CAPTION * 2.0 - 1.0)

## 16:9 ekrandaki yeri: ortası 0, kenarları 1.
func _on_screen(camera: Camera3D, at: Vector3) -> Vector2:
	var seen := camera.global_transform.affine_inverse() * at
	var half := tan(deg_to_rad(camera.fov * 0.5)) * -seen.z
	return Vector2(seen.x / (half * 16.0 / 9.0), seen.y / half) if seen.z < 0.0 else Vector2.INF

# ---- Zafer --------------------------------------------------------------------------

func test_all_ten_owners_chase_and_tumble() -> void:
	var ride := _ride(10, _crew([1.85, 1.2, 2.4, 0.8, 1.6]), true)
	var costumes: Dictionary[StringName, bool] = {}
	for chaser in ride._chasers:
		costumes[chaser.view.castle] = true
	equal("kovalayan sahipler", costumes.size(), Castles.count())
	_play(ride, Getaway.HIT - 0.05)
	check("sahipler yastıktan önce düştü", ride._chasers.all(func(c: Getaway.Chaser) -> bool: return not c.fallen))
	_play(ride, Getaway.SHOTS[4] - 0.4)
	equal("takılıp düşenler", _cues.count(&"trip"), Castles.count() - 1)
	equal("kalabalığın sesi", _cues.count(&"crowd"), 1)
	for what in _cues:
		check("anın sesi yok: %s" % what, Finale.SOUNDS.has(what))
	for i in ride._chasers.size():
		var chaser := ride._chasers[i]
		check("%d. sahip havada kaldı" % i, chaser.dazed and chaser.position.y < 0.12)
		var seen := ride.camera.to_local(chaser.position + Vector3.UP * 0.8)
		check("%d. sahip çerçevenin dışında: %s" % [i, seen], seen.z < -2.0 and absf(seen.x / seen.z) < WIDE)
		for k in i:
			check("%d. ve %d. sahip iç içe" % [i, k], chaser.position.distance_to(ride._chasers[k].position) > 0.55)

func test_the_sun_rises_only_in_the_victory() -> void:
	for grand: bool in [false, true]:
		var ride := _ride(10, _crew([1.85]), grand)
		equal("güneş", ride.air.dawn, 1.0 if grand else 0.0)
		ride.free()

# ---- Zindan -------------------------------------------------------------------------

func test_the_crew_lines_up_behind_the_bars() -> void:
	for heights: Array in CREWS:
		var cell := Dungeon.new()
		_open(cell, 1 + heights.size(), _crew(heights))
		equal("hücredekiler", cell._crew.size(), heights.size())
		for i in cell._crew.size():
			var runner := cell._crew[i]
			check("parmaklığın önünde duruyor", runner.position.z < -0.4)
			check("hücrenin duvarında: %s" % runner.position.x, absf(runner.position.x) < 1.6)
			check("başı tavanda", cell._face(runner).y < LevelLayout.CEILING - 0.2)
			if i > 0:
				check("sıra uzundan kısaya değil", runner.view.tall <= cell._crew[i - 1].view.tall)
				check("yan yana değiller", runner.position.x > cell._crew[i - 1].position.x + 0.2)
		cell.free()

## Parmaklık ve kapıdaki kilit kimsenin yüzünü büsbütün örtmez; filmde herkes kendini görür.
func test_everyone_shows_through_the_bars() -> void:
	var door := (load("res://assets/structure/dungeon_cell_door.glb") as PackedScene).instantiate()
	var faces := PackedVector3Array()
	for part: MeshInstance3D in door.find_children("*", "MeshInstance3D", true, false):
		faces.append_array(part.transform * part.mesh.get_faces())
	door.free()
	var bars := TriangleMesh.new()
	bars.create_from_faces(faces)
	for heights: Array in [[1.5], [1.85, 1.4], [1.85, 1.85, 1.85], [1.85, 1.5, 0.9, 2.4], [1.5, 1.5, 1.5, 1.5, 1.5], [4.4, 1.6, 1.2]]:
		var cell := Dungeon.new()
		_open(cell, 1, _crew(heights))
		var seen: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]   # yakından ve uzaktan, kişi kişi görülen göz
		var looks: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
		for list: Array[PackedInt32Array] in [seen, looks]:
			for part in list:
				part.resize(heights.size())
		for runner in cell._crew:
			runner.view.set_process(false)
		while cell._clock < 7.0:
			cell._physics_process(BEAT)
			cell._process(BEAT)
			var far := int(cell.time > Dungeon.SHOTS[2])
			for i in cell._crew.size():
				var runner := cell._crew[i]
				runner.view.animate(BEAT)
				if cell._clock < 0.3 or (far == 0 and (cell.time > Dungeon.SHOTS[1] or absf(cell.camera.position.x - 0.25 - runner.position.x) > 0.2)):
					continue   # kamera henüz başkasının yüzünde
				var rig := runner.view.rig
				var big := BodyStretch.head_height(runner.view.tall) / BodyStretch.HEAD
				var head := runner.view.global_transform * Transform3D(Basis(rig.turn[HumanRig.HEAD]).scaled(Vector3.ONE * big), rig.at[HumanRig.HEAD])
				for side: float in [-1.0, 1.0]:
					for part: Vector2 in [Vector2.ZERO, Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
						looks[far][i] += 1
						seen[far][i] += int(bars.intersect_segment(cell.camera.position, head * (Vector3(EYE.x * side, EYE.y, EYE.z) + Vector3(part.x, part.y, 0.0) * EYE_HALF)).is_empty())
		for i in cell._crew.size():
			for far in 2:
				var share := float(seen[far][i]) / maxi(looks[far][i], 1)
				check("%s boylarında %d. kişinin gözleri %s görünmüyor: %%%d" % [heights, i + 1, "uzaktan" if far else "yakından", share * 100.0], share > (0.1 if far else 0.3))
			if i > 0:
				check("%s boylarında %d. kişi yanındakinin içinde" % [heights, i + 1], cell._crew[i].position.x > cell._crew[i - 1].position.x + 0.3)
		cell.free()

func test_the_owner_laughs_and_goes_to_bed() -> void:
	var cell := Dungeon.new()
	_open(cell, 1, _crew([1.85, 1.2]))
	_play(cell, 7.0)
	equal("kahkahalar, ilkinde şimşek", _cues, [&"laugh", &"thunder", &"laugh", &"laugh"] as Array[StringName])
	check("sahip gülerken gitti", cell._owner.visible)
	_play(cell, 30.0)
	check("sahip yatmaya gitmedi", not cell._owner.visible)

## Anahtar duvarda asılı durur; en uzunlarının parmak ucu bile yetişemez.
func test_nobody_reaches_the_keys() -> void:
	for heights: Array in CREWS:
		var cell := Dungeon.new()
		_open(cell, 1, _crew(heights))
		await process_frames(2)
		for runner in cell._crew:
			var rig := runner.view.rig
			var gap := (runner.view.global_transform * rig.shoulders()).distance_to(Dungeon.KEYS)
			check("%s m boyundaki anahtara yetişiyor: %s m" % [runner.view.tall, gap], gap > rig.arm_length + HAND * runner.view.girth)
		cell.free()

## Kamyonetin altında hep yol vardır: kırda toprak, denizde iskele.
func test_every_road_has_a_surface() -> void:
	for day in range(1, Castles.count() + 1):
		var theme := CastleThemes.for_day(day)
		var road: GetawayRoad = GetawayPier.new() if theme.outside == CastleTheme.Outside.SEA else GetawayRoad.new()
		add_child(road)
		road.setup(theme)
		for part in road._parts:
			var floor_part := part.get_child(0) as MeshInstance3D
			var box := floor_part.get_aabb()
			check("%d. şatonun yolu kopuk: %s" % [day, box], box.size.z > GetawayRoad.PART - 0.1)
			check("%d. şatonun yolu dar: %s" % [day, box], box.size.x > 3.6 and box.end.y + floor_part.position.y > 0.0)
