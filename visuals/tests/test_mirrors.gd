extends TestCase
## Kendimizi gördüğümüz aynalar: yerleri boş mu, çerçeveleri yerine sığıyor mu, camı doğru yeri gösteriyor mu,
## bakan kendini görüyor mu, yakınında ayna olmayana yük oluyor mu.

const VISUALS := preload("res://visuals/visuals.tscn")
const PLAYER := preload("res://animation/thief_player.tscn")
const RIG := preload("res://gameplay/player_rig.tscn")
const HIDEOUT := "res://levels/castles/hideout.tscn"
const GLASS := Vector2(1.1, 2.1)

func after_each() -> void:
	for child in get_children():
		child.free()

func _layout(day: int) -> LevelLayout:
	var path := HIDEOUT if day == Castles.HIDEOUT else CastleList.scene_for_day(day)
	var castle: Level = (load(path) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	return layout

## Şatoyu süsleriyle kurar; aynaların gözünü döndürür.
func _dressed(day: int) -> MirrorEye:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	var castle: Level = (load(HIDEOUT if day == Castles.HIDEOUT else CastleList.scene_for_day(day)) as PackedScene).instantiate()
	castle.day = day
	add_child(castle)
	EventBus.castle_ready.emit(day)
	return visuals.find_children("*", "MirrorEye", true, false)[0]

func _air() -> CastleAir:
	var air := CastleAir.new()
	add_child(air)
	return air

## Boşlukta duran ayna; modeli yoktur.
func _glass(eye: MirrorEye, at: Transform3D, bend := Vector4(1.0, 1.0, 0.0, 0.0)) -> MirrorGlass:
	var sheet := MirrorGlass.sheet(at, GLASS)
	add_child(sheet)
	eye.add(sheet, 12.0, bend)
	return eye.glasses[-1]

func _eye() -> MirrorEye:
	var eye := MirrorEye.new(_air())
	add_child(eye)
	eye.set_process(false)
	eye.size = Vector2i(330, 630)
	return eye

## Bir noktanın kameranın resmindeki yeri; ortası 0, kenarları -1 ve 1.
func _seen_at(camera: Camera3D, point: Vector3) -> Vector2:
	var local := camera.global_transform.affine_inverse() * point
	var clip := camera.get_camera_projection() * Vector4(local.x, local.y, local.z, 1.0)
	return Vector2(clip.x, clip.y) / clip.w

func _flat(box: AABB) -> Rect2:
	return Rect2(box.position.x, box.position.z, box.size.x, box.size.z)

# ---- Yerleri ----------------------------------------------------------------------------

func test_every_castle_has_mirrors_on_free_walls() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var stands := Mirrors.stands(layout)
		check("%d. şatoda ayna az ya da çok: %d" % [day, stands.size()], stands.size() >= 2 and stands.size() <= Mirrors.MOST)
		var rooms := {}
		for stand in stands:
			var what := "%d. şato, %s" % [day, stand.room.id]
			rooms[stand.room.id] = true
			var box := stand.box(1.0)
			check(what + ": odanın dışında", layout.room_at(stand.wall * Vector3(0.0, 0.5, 1.0)) == stand.room.id and not stand.room.open_sky)
			check(what + ": önünde mobilya var", not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.box().intersects(box)))
			check(what + ": merdivenin üstünde", not layout.stairs.any(func(s: LevelLayout.Stairs) -> bool: return s.box().intersects(box)))
			check(what + ": açılan kapı çarpıyor", not DoorLeaf.when_open(layout).any(func(leaf: AABB) -> bool: return leaf.intersects(box)))
			for p in layout.points:
				if p.kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.SWITCH, LevelMarker.Kind.STATION]:
					check(what + ": %s aynanın dibinde" % p.tag, not box.has_point(p.pos))
				elif p.kind == LevelMarker.Kind.HAZARD:
					check(what + ": %s aynanın dibinde" % p.tag, not p.zone.intersects(box))
			# Arkası duvardır: camın çevresinde kapı, pencere ya da geçit yoktur.
			for o in layout.openings:
				var door := stand.wall.affine_inverse() * o.pos
				var half := 2.0 if o.edge == LevelLayout.Edge.WIDE else 1.2
				check(what + ": kapının ağzında ya da direğinde", absf(door.y) > 1.0 or absf(door.z) > 0.6 or absf(door.x) > Mirrors.TALL.x / 2.0 + half)
		equal("%d. şatoda iki ayna aynı odada" % day, rooms.size(), stands.size())

## Aynanın dibine halı, yığın, döküntü; üstüne askı, flama ve afiş gelmez.
func test_dressing_leaves_the_mirror_alone() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		var theme := CastleThemes.for_day(day)
		var laid: Array[AABB] = []
		for rug in FloorRugs.places(layout):
			laid.append(rug * AABB(Vector3(-0.5, -0.1, -0.5), Vector3(1.0, 0.2, 1.0)))
		var heaps := RoomHeaps.places(layout, theme)
		for kind: RoomSets.Heap in heaps:
			for spot: Transform3D in heaps[kind]:
				laid.append(spot * RoomHeapMesh.BOX)
		var hung: Array[Vector3] = []
		for flag in WallHangings.banner_spots(layout, LevelKit.bounds(StringName("props/%s" % theme.banner))):
			hung.append(flag.origin)
		var pegs := WallPegs.places(layout, theme)
		for kind: WallPegs.Kind in pegs:
			for spot: Transform3D in pegs[kind]:
				hung.append(spot.origin)
		for row in WantedPosters.places(layout, theme):
			for poster: Transform3D in row:
				hung.append(poster.origin)
		for stand in Mirrors.stands(layout):
			var what := "%d. şato, %s" % [day, stand.room.id]
			var frame := stand.wall * AABB(Vector3(-Mirrors.TALL.x / 2.0, 0.0, Mirrors.TOP), Vector3(Mirrors.TALL.x, Mirrors.TALL.y, Mirrors.FOOT + Mirrors.TALL.z - Mirrors.TOP))
			check(what + ": halı ya da yığın aynanın içinde", not laid.any(func(box: AABB) -> bool: return _flat(box).intersects(_flat(frame)) and absf(box.position.y - stand.wall.origin.y) < 1.0))
			for at in hung:
				var local := stand.wall.affine_inverse() * at
				check(what + ": duvardaki süs aynanın arkasında", local.y < -0.5 or local.y > LevelLayout.CEILING or local.z < 0.0 or local.z > 1.0 or absf(local.x) > Mirrors.TALL.x / 2.0 + 0.3)

func test_frames_fit_their_place() -> void:
	var frames: Array[StringName] = [Mirrors.CREW, Mirrors.GILDED]
	for id in Mirrors.FRAMES:
		if Mirrors.FRAMES[id] not in frames:
			frames.append(Mirrors.FRAMES[id])
	equal("çerçeve sayısı", frames.size(), 5)
	for id in Mirrors.FRAMES:
		check("%s diye bir şato yok" % id, range(1, Castles.count() + 1).any(func(day: int) -> bool: return CastleThemes.for_day(day).id == id))
	for frame in frames:
		var room := Mirrors.HUGE if frame == Mirrors.CREW else Mirrors.TALL
		var box := LevelKit.bounds(frame)
		check("%s: yere basmıyor %.3f" % [frame, box.position.y], box.position.y < 0.005 and box.position.y > -0.05)
		check("%s: yerine sığmıyor %s" % [frame, box], box.size.x <= room.x and box.end.y <= room.y and box.end.z <= room.z and absf(box.get_center().x) < 0.05)
		check("%s: duvarın içine giriyor %.3f" % [frame, box.position.z], box.position.z > -0.08)
		var model := LevelKit.create(frame)
		add_child(model)
		var glass := model.find_child(MirrorGlass.PART, true, false) as MeshInstance3D
		check("%s: camı yok" % frame, glass != null)
		var pane := glass.mesh.get_aabb()
		check("%s: camın başlangıcı ortasında değil %s" % [frame, pane.get_center()], Vector2(pane.get_center().x, pane.get_center().y).length() < 0.01)
		check("%s: cam küçük %s" % [frame, pane.size], pane.size.x > 1.0 and pane.size.y > 1.9)
		var points: PackedVector3Array = glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = glass.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
		var face := range(points.size()).filter(func(i: int) -> bool: return points[i].z > pane.end.z - 0.001)
		check("%s: camın yüzü +Z'ye bakmıyor" % frame, not face.is_empty() and face.all(func(i: int) -> bool: return normals[i].z > 0.6))
		if frame != Mirrors.CREW:
			check("%s: armasının yeri yok" % frame, model.find_child("badge", true, false) != null)
			check("%s: ışığı yok" % frame, model.find_child("wick_*", true, false) != null or model.find_child("glow", true, false) != null)
		model.free()

## Boydan boya kendini görmek için camın üst kenarı gözün, alt kenarı dizin hizasına yetmelidir. Üsteki ayna cüceye de
## boydan boya yeter, şatolardakiler dizinden yukarısını gösterir.
func test_everyone_sees_the_body_in_the_glass() -> void:
	for day: int in [Castles.HIDEOUT, 1, 2, 7]:
		var eye := _dressed(day)
		for glass in eye.glasses:
			if glass.size.y < 1.5:
				continue
			var at := glass.plane()
			near("%d. gün: duvara yaslanan ayna dik gibi gösterir" % day, at.basis.z.y, 0.0, 0.0001)
			var foot := floorf(at.origin.y / LevelLayout.STOREY) * LevelLayout.STOREY + LevelLayout.FLOOR_TOP
			for away: float in [0.8, 2.0, 4.0]:
				for height: float in [Tuning.HEIGHT_MIN, 1.0, Tuning.HEIGHT_BASE]:
					var head := at.origin + at.basis.z * away
					head.y = foot + height - BodyTuning.EYE_BELOW_TOP
					for part: float in [0.02 if height >= 1.0 or day == Castles.HIDEOUT else 0.3, 1.0]:
						# Ayağın ya da başın aynadaki yeri: gözle eşi arasındaki doğrunun camı kestiği nokta.
						var point := Vector3(head.x, foot + height * part, head.z)
						var twin := point - at.basis.z * (point - at.origin).dot(at.basis.z) * 2.0
						var hit: Variant = Plane(at.basis.z, at.origin).intersects_segment(head, twin)
						var local := (at.affine_inverse() * (hit as Vector3)).y - glass.rise
						check("%d. gün, %.2f m, %.1f m uzaktan: %s görünmüyor (%.2f)" % [day, height, away, "başı" if part == 1.0 else "ayağı", local], absf(local) < glass.span.y / 2.0)
		for child in get_children():
			child.free()

# ---- Camı -------------------------------------------------------------------------------

## Yansımanın resminde bir nokta, camda göründüğü yerdedir; sağı solu gölgelendirici çevirir.
func test_the_reflection_lands_where_a_mirror_shows_it() -> void:
	var eye := _eye()
	var random := RandomNumberGenerator.new()
	random.seed = 7
	for i in 12:
		var place := Transform3D(Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, random.randf_range(0.0, 0.1)), Vector3(random.randf_range(-9, 9), 1.3, random.randf_range(-9, 9)))
		var glass := _glass(eye, place)
		var from := place * Vector3(random.randf_range(-1.5, 1.5), random.randf_range(-0.8, 1.0), random.randf_range(0.3, 6.0))
		eye.aim(glass, from)
		for k in 6:
			var on_glass := Vector2(random.randf_range(-0.5, 0.5), random.randf_range(-0.5, 0.5))
			var hit := place * Vector3(on_glass.x * GLASS.x, on_glass.y * GLASS.y, 0.0)
			var way := (hit - from).bounce(place.basis.z).normalized()
			var seen := _seen_at(eye.camera, hit + way * random.randf_range(0.5, 6.0))
			check("%d: %s yerine %s" % [i, on_glass, seen], (seen * Vector2(-0.5, 0.5)).distance_to(on_glass) < 0.002)

## Duvara yaslanan aynanın resmi, aynı yerde dimdik duran ve altından bir karış daha uzun olan aynanınkidir.
func test_a_leaning_mirror_shows_the_room_upright() -> void:
	var eye := _eye()
	var from := Vector3(0.4, 0.5, 1.8)
	var thing := Vector3(0.2, 0.4, 2.0)
	var upright := Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.0, 1.5, 0.0))
	var longer := MirrorGlass.sheet(upright.translated_local(Vector3.DOWN * MirrorGlass.LOW / 2.0), GLASS + Vector2(0.0, MirrorGlass.LOW))
	add_child(longer)
	eye.add(longer, 12.0)
	eye.aim(eye.glasses[-1], from)
	var seen := _seen_at(eye.camera, thing)
	eye.aim(_glass(eye, upright * Transform3D(Basis(Vector3.RIGHT, -0.06), Vector3.ZERO)), from)
	check("yaslanan ayna başka gösteriyor: %s yerine %s" % [seen, _seen_at(eye.camera, thing)], _seen_at(eye.camera, thing).distance_to(seen) < 0.001)

## Eğri ayna döşemenin altını göstermez: resminin alt kenarı camın alt kenarındadır.
func test_bent_glass_shows_nothing_under_the_floor() -> void:
	var eye := _eye()
	for bend in Mirrors.BENDS:
		var place := Transform3D(Basis(), Vector3(0.0, 1.3, 0.0))
		var glass := _glass(eye, place, bend)
		eye.aim(glass, Vector3(0.2, 1.7, 2.5))
		var low := _seen_at(eye.camera, place * Vector3(0.0, -GLASS.y / 2.0, 0.0)).y
		check("%s: resim camın altına iniyor (%.2f)" % [bend, low], low <= -0.999)
		check("%s: cam resmin dışına bakıyor %s" % [bend, glass.span], glass.span.x > GLASS.x * bend.x - 0.001 and glass.span.y > GLASS.y * bend.y - 0.001)

## Kapalı odada duvardan duvara, balkonda aşağıdaki salonun ötesine kadar görünür.
func test_the_reflection_reaches_the_far_wall() -> void:
	for day in range(1, Castles.count() + 1):
		var layout := _layout(day)
		for stand in Mirrors.stands(layout):
			var place := stand.wall.translated_local(Vector3(0.0, 1.3, Mirrors.FOOT))
			var deep := Mirrors.depth(layout, place)
			var open := CastleWalls.clear_path(layout, place.origin + place.basis.z * 0.1, place.basis.z, 30.0)
			check("%d. şato, %s: yansıma %.1f m'de bitiyor, önü %.1f m açık" % [day, stand.room.id, deep, open], deep >= minf(open, Mirrors.FARTHEST - 0.5) and deep <= Mirrors.FARTHEST)

## Bir anda tek yansıma çizilir: ekranda en büyük duran ayna.
func test_the_biggest_glass_is_live() -> void:
	var eye := _eye()
	var near_one := _glass(eye, Transform3D(Basis(), Vector3(-2.0, 1.3, 0.0)))
	var far_one := _glass(eye, Transform3D(Basis(), Vector3(2.0, 1.3, -3.0)))
	var from := Vector3(-1.5, 1.7, 2.5)
	equal("yakındaki seçilir", MirrorEye.best_of(eye.glasses, from, null), near_one)
	equal("arkasına geçince öteki", MirrorEye.best_of(eye.glasses, Vector3(1.0, 1.7, -0.5), null), far_one)
	equal("hepsi uzaksa hiçbiri", MirrorEye.best_of(eye.glasses, Vector3(0.0, 1.7, 14.0), null), null)
	equal("ikisinin de arkasından bakana hiçbiri", MirrorEye.best_of(eye.glasses, Vector3(0.0, 1.7, -4.0), null), null)
	var twin := _glass(eye, Transform3D(Basis(), Vector3(1.0, 1.3, 0.0)))
	var pair: Array[MirrorGlass] = [near_one, twin]
	var between := Vector3(-0.45, 1.7, 2.0)
	equal("ikisi de aynı uzaklıktayken elindeki kalır", MirrorEye.best_of(pair, between, near_one), near_one)
	equal("öteki tutuluyorsa o kalır", MirrorEye.best_of(pair, between, twin), twin)

## Yakınında ayna olmayan oyuncuya hiçbir yansıma çizilmez.
func test_no_mirror_near_costs_nothing() -> void:
	var eye := _dressed(1)
	check("şatoda canlı ayna var", eye.glasses.size() >= 2)
	await frames(3)
	equal("ayna çizilmiyor", eye.render_target_update_mode, SubViewport.UPDATE_DISABLED)
	equal("yakındaki alevlerin gölgesi bir daha çizilmiyor", eye.positional_shadow_atlas_size, 0)
	check("duvarların arkasındaki odalar yansıma için de çizilmiyor", eye.use_occlusion_culling)
	for glass in eye.glasses:
		var part := glass.get_parent() as MeshInstance3D
		check("camlar birbirini görmez", part.layers & eye.camera.cull_mask == 0)
	for child in get_children():
		if child is Level:
			child.free()
	check("şatoyla birlikte kapanır", eye.glasses.is_empty())

## Yansıma, camın ekranda tuttuğu yerden çok daha keskin çizilmez; boyu yürürken gidip gelmez.
func test_a_far_glass_is_drawn_small() -> void:
	var eye := _eye()
	var glass := _glass(eye, Transform3D(Basis.IDENTITY, Vector3(0.0, 1.3, 0.0)))
	var screen := SubViewport.new()
	screen.size = Vector2i(1280, 720)
	add_child(screen)
	var viewer := Camera3D.new()
	screen.add_child(viewer)
	var seen: Array[int] = []
	for away: float in [0.4, 2.0, 4.0, 8.0]:
		eye._turn_to(null, screen)
		eye._turn_to(glass, screen)
		viewer.position = Vector3(0.0, 1.3, away)
		eye._fit(viewer, screen)
		seen.append(eye.size.x * eye.size.y)
		var tall := screen.size.y / (2.0 * tan(deg_to_rad(viewer.fov) / 2.0)) / away * glass.span.y
		check("%.1f m: %d satırlık cama %d satır az" % [away, tall, eye.size.y], eye.size.y >= minf(tall, sqrt(MirrorEye.PIXELS[CastleAtmosphere.Quality.MEDIUM] * glass.span.y / glass.span.x) - 1.0))
	near("dibinde en keskini", seen[0], MirrorEye.PIXELS[CastleAtmosphere.Quality.MEDIUM], 2000.0)
	check("uzaklaştıkça küçülmüyor: %s" % [seen], seen[0] >= seen[1] and seen[1] > seen[2] and seen[2] >= seen[3] and seen[3] * 7 < seen[0])
	var changes := 0
	var last := eye.size
	for i in 40:
		viewer.position.z = 4.0 + 0.35 * sin(i * 0.9)
		eye._fit(viewer, screen)
		changes += int(eye.size != last)
		last = eye.size
	check("bir adım gidip gelende boyu %d kez değişti" % changes, changes <= 2)

## Oyuncu kamerasının gördüğü bütün katmanları ayna da görür; yalnız bakanın başsız gövdesi ve camlar kalmaz.
func test_the_mirror_shows_the_whole_thief() -> void:
	var eye := _eye()
	var own := Camera3D.new()
	add_child(own)
	var body: PlayerBody = PLAYER.instantiate()
	add_child(body)
	var rig: PlayerRig = RIG.instantiate()
	body.add_child(rig)
	await frames(5)
	var view: ThiefView = body.get_node("ThiefView")
	check("bakan kendi gözünde", view._headless != null and view._headless.visible)
	var hidden := own.cull_mask & ~eye.camera.cull_mask
	equal("aynanın görmedikleri", hidden, ThiefView.OWN_EYES | MirrorGlass.LAYER | CastleAir.MOON_LAYER)
	equal("başsız gövde aynada görünmez", view._headless.layers & eye.camera.cull_mask, 0)
	check("bütün gövdesi aynada", view._mesh.layers & eye.camera.cull_mask != 0)
	equal("bütün gövdesi kendi gözünde değil", view._mesh.layers & rig.camera.cull_mask, 0)
	for part: GeometryInstance3D in view.find_children("*", "GeometryInstance3D", true, false):
		if part != view._headless and part.is_visible_in_tree():
			check("%s aynada yok" % part.name, part.layers & eye.camera.cull_mask != 0)

## Karşısındaki aynada kendi yüzünü gören bunu bilir; başını çevirince ya da ayna uzaklaşınca bilmez.
func test_the_thief_knows_the_mirror_sees_the_face() -> void:
	var eye := _eye()
	var glass := _glass(eye, Transform3D(Basis(), Vector3(0.0, 1.3, 0.0)))
	var facing := Transform3D(Basis(), Vector3(0.1, 1.75, 1.8))
	check("karşısından bakan görür", glass.shows_face(facing))
	check("başını çeviren görmez", not glass.shows_face(facing * Transform3D(Basis(Vector3.UP, 1.0))))
	check("sırtını dönen görmez", not glass.shows_face(facing * Transform3D(Basis(Vector3.UP, PI))))
	check("camın yanından bakan görmez", not glass.shows_face(facing.translated(Vector3.RIGHT)))
	check("camdan uzun olan görmez", not glass.shows_face(facing.translated(Vector3.UP * 2.0)))
	var body: PlayerBody = PLAYER.instantiate()
	add_child(body)
	var rig: PlayerRig = RIG.instantiate()
	body.add_child(rig)
	await frames(3)
	var view: ThiefView = body.get_node("ThiefView")
	eye.glass = glass
	glass.clear = 1.0
	rig.set_process(false)
	rig.camera.global_transform = facing
	eye._tell(rig.camera)
	check("bakana haber gider", view.before_mirror)
	glass.clear = 0.2
	eye._tell(rig.camera)
	check("eski görüntüyü gösteren ayna sayılmaz", not view.before_mirror)
	glass.clear = 1.0
	eye._tell(rig.camera)
	eye.close()
	check("ayna kapanınca biter", not view.before_mirror)

## Elektrik kesilince uzaktaki aynanın eski görüntüsü de kararır.
func test_power_cut_darkens_the_old_picture() -> void:
	var eye := _dressed(1)
	await frames(MirrorEye.WARM_UP + eye.glasses.size() + 3)
	EventBus.power_changed.emit(false)
	await frames(40)
	for glass in eye.glasses:
		check("ayna karanlıkta parlıyor (%.2f)" % glass.lit, glass.lit < 0.5)
