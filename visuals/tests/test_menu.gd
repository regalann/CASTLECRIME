extends TestCase
## Ana menünün arkasındaki sahne: ne zaman açılıp kapanır, başlığın ve kelimelerin yerine girer mi.

const VISUALS := preload("res://visuals/visuals.tscn")
const TICK := 1.0 / 30.0
## Ekranın payı olarak, 16:9'da: başlığın rafının altı, kelimelerin üstü, ortadaki ad levhasının iki yanı.
const SHELF := 378.0 / 1080.0
const WORDS := 810.0 / 1080.0
const PLATE := Vector2(750.0, 1170.0) / 1920.0
const LATEST := 18   # kare; arayüz geceyi 20 kare bekler, sonra onsuz açılır

var view: MenuView

func before_each() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	view = visuals.get_node(^"MenuView")

func after_each() -> void:
	view.lower()

## Sahne görünene kadar geçen kare sayısı.
func _open() -> int:
	get_tree().call_group(MenuView.GROUP, &"raise")
	for i in LATEST:
		if view.visible:
			return i
		await get_tree().process_frame
	return LATEST

func test_the_scene_waits_behind_the_wall() -> void:
	view.raise()
	check("sahne menüyü bekletiyor", view.stage == null)
	await process_frames(MenuView.PATIENCE)
	check("sahne kurulmadı", view.stage is NightWatch)
	check("sahne çizilmeden göründü", not view.visible)
	check("hazır sahne geç göründü", await _open() < LATEST - MenuView.PATIENCE and view.visible)
	check("menüde oyunun dünyası da çiziliyor", get_viewport().disable_3d)
	var stage := view.stage
	await _open()
	equal("açık sahne yeniden kuruldu", view.stage, stage)
	view.lower()
	check("menü kapanınca sahne kaldı", view.stage == null and not view.visible and not get_viewport().disable_3d)

func test_a_closed_menu_opens_nothing() -> void:
	view.raise()
	view.lower()
	await process_frames(LATEST)
	check("kapanan menünün sahnesi açıldı", view.stage == null)
	view.raise()
	await process_frames(MenuView.PATIENCE + 1)
	EventBus.session_started.emit()
	await process_frames(LATEST)
	check("oda açılınca sahne kaldı", view.stage == null and not view.visible)

## Sahne tür tür belirir: hiçbir karede birden çok yeni malzeme türü istenmez, sonunda hiçbir parça saklı kalmaz.
func test_the_scene_unfolds_kind_by_kind() -> void:
	for day in range(1, Castles.count() + 1):
		view.show_castle(day)
		await process_frames(1)
		var parts := view.stage.find_children("*", "GeometryInstance3D", true, false)
		var layers: Dictionary[int, int] = {}
		for part: GeometryInstance3D in parts:
			layers[part.get_instance_id()] = part.layers
		view._unfold()
		await get_tree().process_frame
		var seen: Dictionary[String, bool] = {}
		var frames := 0
		while frames < LATEST:
			var known := seen.size()
			var biggest := 0
			for part: GeometryInstance3D in parts:
				if part.layers != 0:
					var looks := MenuView.looks_of(part)
					biggest = maxi(biggest, looks.size())
					for look in looks:
						seen[look] = true
			check("%d. gün: bir karede %d yeni tür" % [day, seen.size() - known], seen.size() - known <= maxi(biggest, 1))
			if parts.all(func(part: GeometryInstance3D) -> bool: return part.layers != 0):
				break
			frames += 1
			await get_tree().process_frame
		check("%d. gün: sahne geç hazır: %d kare" % [day, frames], MenuView.PATIENCE + 1 + frames + 1 + MenuView.WARM_UP <= LATEST)
		check("%d. gün: %d tür" % [day, seen.size()], seen.size() >= 6)
		for part: GeometryInstance3D in parts:
			equal("%d. gün: %s başka katmanda" % [day, part], part.layers, layers[part.get_instance_id()])

func test_every_castle_takes_its_turn() -> void:
	var seen: Dictionary[int, bool] = {}
	var before := 0
	for i in 300:
		var day := MenuView._next_day()
		check("olmayan şato: %d" % day, day >= 1 and day <= Castles.count())
		check("aynı şato art arda geldi", day != before)
		before = day
		seen[day] = true
	equal("görünen şatolar", seen.size(), Castles.count())

## Her şatoda, boylar değiştikçe de: ekip başlığın altında, kamyonet kelimelerin üstünde, şato levhanın sağında.
func test_the_words_stay_clear() -> void:
	for day in range(1, Castles.count() + 1):
		view.show_castle(day)
		var watch: NightWatch = view.stage
		equal("%d. gün: ekip" % day, watch._van.riders.size(), Tuning.MAX_PLAYERS)
		_check_frame(watch, day)
		_check_castle(watch, day)
		while watch._clock < NightWatch.TURN * 3.0:
			watch._physics_process(TICK)
			watch._process(TICK)
			if watch._hose == null and fmod(watch._clock, 1.0) < TICK:
				_check_frame(watch, day)

func _check_frame(watch: NightWatch, day: int) -> void:
	for rider in watch._van.riders:
		var seat: Node3D = rider.get_parent()
		var head := _on_screen(watch.camera, seat.global_position + Vector3.UP * rider.tall * (1.05 if rider.standing else 0.55))
		check("%d. gün: %.2f m boyundaki başlığa giriyor: %s" % [day, rider.tall, head], head.y > SHELF)
		check("%d. gün: %.2f m boyundaki ad levhasına giriyor: %s" % [day, rider.tall, head], head.x > 0.02 and head.x < PLATE.x)
	for corner: Vector3 in [Vector3(-0.95, 0.0, -1.8), Vector3(0.95, 0.0, -1.8), Vector3(-0.95, 0.0, 1.6)]:
		var low := _on_screen(watch.camera, watch._van.position + corner)
		check("%d. gün: kamyonet kelimelere giriyor: %s" % [day, low], low.y < WORDS)

func _check_castle(watch: NightWatch, day: int) -> void:
	var low := Vector2.INF
	var high := -Vector2.INF
	for part: MeshInstance3D in watch._castle.get_children():
		for point in part.mesh.get_faces():
			var at := _on_screen(watch.camera, part.global_transform * point)
			low = low.min(at)
			high = high.max(at)
	check("%d. gün: şato yerinde değil: %s, %s" % [day, low, high], low.x > PLATE.y and high.x < 1.0 and low.y > SHELF and high.y < WORDS)

## 16:9 ekrandaki yeri: sol üst köşe 0, sağ alt köşe 1.
func _on_screen(camera: Camera3D, at: Vector3) -> Vector2:
	var seen := camera.global_transform.affine_inverse() * at
	var half := tan(deg_to_rad(NightWatch.VIEW * 0.5)) * -seen.z
	return Vector2(0.5 + 0.5 * seen.x / (half * NightWatch.WIDE), 0.5 - 0.5 * seen.y / half) if seen.z < 0.0 else Vector2.INF

## Şatonun dibi tepenin düzlüğünden taşmaz, büyük yoldan ayrılan yol kapısına varır; yamacın ağaçları önünü kapatmaz.
func test_the_castle_sits_on_its_hill() -> void:
	for day in range(1, Castles.count() + 1):
		view.show_castle(day)
		var watch: NightWatch = view.stage
		var hill: CastleHill = watch.get_children().filter(func(n: Node) -> bool: return n is CastleHill)[0]
		var keep: MeshInstance3D = watch._castle.get_child(0)
		var hangs := 0.0
		for point in keep.mesh.get_faces():
			var at := hill.global_transform.affine_inverse() * keep.global_transform * point
			if at.y < hill.high + 0.2:
				hangs = maxf(hangs, at.y - hill.height(Vector2(at.x, at.z)))
		check("%d. gün: şatonun köşesi havada: %.2f m" % [day, hangs], hangs < 0.25)
		var gate := hill.global_transform.affine_inverse() * watch._castle.global_transform * (watch._castle as CastleModel.Afar).gate
		check("%d. gün: yol kapıya varmıyor" % day, hill.way[-1].distance_to(Vector2(gate.x, gate.z)) < 0.5)
		check("%d. gün: yolda fener yok" % day, hill.lamps.size() >= 3)
		var eye := Vector2(NightWatch.EYE.x, NightWatch.EYE.z) - Vector2(hill.position.x, hill.position.z)
		for tree in hill.trees:
			var ahead := absf(Vector2(tree.origin.x, tree.origin.z).angle_to(eye)) < 0.5
			var tip := tree.origin.y + tree.basis.get_scale().y * CastleHill.TREE_TALL
			check("%d. gün: ağaç şatonun önünde" % day, not ahead or tip < hill.high + 1.0)
			check("%d. gün: ağaç yolda" % day, not hill._is_near_way(Vector2(tree.origin.x, tree.origin.z), CastleHill.WAY * 0.5))

func test_height_only_changes_hands() -> void:
	view.show_castle(1)
	var watch: NightWatch = view.stage
	var sum := func() -> float: return watch._van.riders.reduce(func(total: float, r: VanRider) -> float: return total + r.tall, 0.0)
	var whole: float = sum.call()
	var before := watch._van.riders.map(func(r: VanRider) -> float: return r.tall)
	var gave := 0
	while watch._clock < NightWatch.TURN * 12.0:
		var had := watch._hose
		watch._physics_process(TICK)
		watch._process(TICK)
		gave += int(had != null and watch._hose == null)
		for rider in watch._van.riders:
			check("boy sınırın dışında: %s" % rider.tall, rider.tall >= NightWatch.SHORTEST - 0.001 and rider.tall <= NightWatch.TALLEST + 0.001)
	near("boy yoktan var oldu", sum.call(), whole, 0.001)
	check("kimse boy vermedi: %d" % gave, gave >= 9)
	check("boylar aynı kaldı", before != watch._van.riders.map(func(r: VanRider) -> float: return r.tall))
	await get_tree().create_timer(1.0).timeout
	check("eski hortumlar birikti", watch.get_children().filter(func(n: Node) -> bool: return n is HeightHose).size() <= 2)
