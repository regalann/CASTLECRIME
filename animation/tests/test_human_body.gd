extends TestCase
## Oyuncunun iskeleti insan gibi mi: eklemler dönebildiğinden çok dönmüyor, kollar gövdeye girmiyor,
## inen ayağının üstüne iniyor, birden yön değiştirenin bacakları dolanmıyor.

const PLAYER := preload("res://animation/thief_player.tscn")
const MOVES: Array[String] = [
	"dururken", "yürürken", "koşarken", "yana koşarken", "sağa sola giderken", "ileri geri giderken",
	"olduğu yerde dönerken", "birden arkasını dönerken", "koşup dönerken", "çömelip yürürken", "çömelip yana giderken",
	"sessiz yürürken", "sessizce yana giderken",
]

func before_each() -> void:
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(2000, 1, 2000)
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child(floor_body)

func after_each() -> void:
	for child in get_children():
		child.free()

func _thief(height: float, at := Vector3.ZERO) -> ThiefView:
	var body: PlayerBody = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	body.position = at
	add_child(body)
	var view: ThiefView = body.get_node("ThiefView")
	view.set_process(false)
	return view

func _drive(views: Array[ThiefView]) -> void:
	await get_tree().physics_frame
	for view in views:
		view.animate(1.0 / 60.0)

func _command(body: PlayerBody, how: String, frame: int) -> void:
	var back_and_forth := 1.0 if (frame / 25) % 2 else -1.0
	body.wants_crouch = how.begins_with("çömelip")
	body.wants_sneak = how.begins_with("sessiz")
	body.wants_run = how in ["koşarken", "yana koşarken", "koşup dönerken"]
	match how:
		"yürürken", "koşarken", "çömelip yürürken", "sessiz yürürken":
			body.move_input = Vector2(0, -1) if frame < 90 else Vector2.ZERO
		"yana koşarken", "çömelip yana giderken", "sessizce yana giderken":
			body.move_input = Vector2(1, 0) if frame < 90 else Vector2.ZERO
		"sağa sola giderken":
			body.move_input = Vector2(back_and_forth, 0)
		"ileri geri giderken":
			body.move_input = Vector2(0, back_and_forth)
		"olduğu yerde dönerken":
			body.rotation.y += deg_to_rad(4.0)
		"birden arkasını dönerken":
			body.rotation.y += PI * 0.8 if frame % 40 == 20 else 0.0
		"koşup dönerken":
			body.move_input = Vector2(0, -1)
			body.rotation.y += deg_to_rad(3.0)

func test_joints_bend_like_a_human() -> void:
	for height: float in [0.5, 1.0, 1.85, 2.7, 7.25]:
		var views: Array[ThiefView] = []
		var worst: Array[Dictionary] = []
		for how in MOVES:
			views.append(_thief(height, Vector3(views.size() % 4, 0.0, views.size() / 4) * 60.0))
			worst.append({})
		for frame in 130:
			for n in views.size():
				_command(views[n].get_parent(), MOVES[n], frame)
			await _drive(views)
			for n in views.size():
				_measure(views[n], worst[n])
		for n in views.size():
			var name := "%.2f m, %s" % [height, MOVES[n]]
			check("%s: diz %.0f derece büküldü" % [name, worst[n].knee], worst[n].knee < 156.0)
			check("%s: ayak ucu %.0f derece kalktı" % [name, worst[n].ankle_up], worst[n].ankle_up < 45.0)
			check("%s: ayak ucu %.0f derece indi" % [name, worst[n].ankle_down], worst[n].ankle_down < 66.0)
			check("%s: bel %.0f derece burkuldu" % [name, worst[n].waist], worst[n].waist < 68.0)
			check("%s: boyun %.0f derece büküldü" % [name, worst[n].neck], worst[n].neck < 74.0)
			check("%s: kol gövdenin %.2f m içinde" % [name, worst[n].arm], worst[n].arm < 0.06)
			views[n].get_parent().free()

func _measure(view: ThiefView, worst: Dictionary) -> void:
	var rig := view.rig
	for side in 2:
		var hip := HumanRig.L_UPPER_LEG + side * 3
		var thigh := rig.at[hip + 1] - rig.at[hip]
		var shin := rig.at[hip + 2] - rig.at[hip + 1]
		var ankle := rig.ankle_bend(side).x
		_most(worst, "knee", rad_to_deg(thigh.angle_to(shin)))
		_most(worst, "ankle_up", ankle)
		_most(worst, "ankle_down", -ankle)
		var arm := HumanRig.L_LOWER_ARM + side * 4
		for point: Vector3 in [rig.at[arm], (rig.at[arm] + rig.at[arm + 1]) * 0.5, rig.at[arm + 1]]:
			_most(worst, "arm", rig._off_body(point, 0.0).length() / view.girth)
	var waist := rig.turn[HumanRig.HIPS].inverse() * rig.turn[HumanRig.CHEST]
	_most(worst, "waist", absf(rad_to_deg(wrapf(2.0 * atan2(waist.y, waist.w), -PI, PI))))
	var neck := rig.turn[HumanRig.CHEST].inverse() * rig.turn[HumanRig.HEAD] * Vector3.UP
	_most(worst, "neck", rad_to_deg(neck.angle_to(Vector3.UP)))

func _most(worst: Dictionary, what: String, value: float) -> void:
	worst[what] = maxf(worst.get(what, -INF), value)

## Dümdüz aşağı düşenin ayakları düştüğü yerde kalmaz, onunla birlikte iner.
func test_lands_on_its_feet() -> void:
	var views: Array[ThiefView] = []
	for height: float in [0.5, 1.85, 7.25]:
		views.append(_thief(height, Vector3(views.size() * 40.0, 3.0, 0.0)))
	for i in 170:
		await _drive(views)
	for view in views:
		var body: PlayerBody = view.get_parent()
		check("%.2f m: yere indi" % body.height, body.is_grounded())
		for side in 2:
			near("%.2f m: ayağı yerde" % body.height, view.stepper.feet[side].at.y, 0.0, 0.02)
			var ankle := view.rig.at[HumanRig.L_FOOT + side * 3].y
			check("%.2f m: bileği yerden %.2f m yukarıda" % [body.height, ankle], ankle < view.rig.ankle_height * 1.6)

## Birden ters yöne giden, bacakları açılıp yere çökmez: adımını tersine çevirir.
func test_reverses_without_sinking() -> void:
	var views: Array[ThiefView] = []
	for height: float in [1.0, 1.85, 2.7, 4.4]:
		for how in ["sağa sola giderken", "ileri geri giderken"]:
			var view := _thief(height, Vector3(views.size() * 40.0, 0.0, 0.0))
			view.set_meta(&"how", how)
			views.append(view)
	var lowest := PackedFloat32Array()
	lowest.resize(views.size())
	lowest.fill(INF)
	for frame in 150:
		for view in views:
			_command(view.get_parent(), view.get_meta(&"how"), frame)
		await _drive(views)
		for n in views.size():
			lowest[n] = minf(lowest[n], views[n].rig.at[HumanRig.HIPS].y / views[n].rig.hips_height)
	for n in views.size():
		check("%.2f m, %s: kalçası boyunun %.2f katına indi" % [(views[n].get_parent() as PlayerBody).height, views[n].get_meta(&"how"), lowest[n]],
				lowest[n] > 0.74)

## Sağa sola gidip gelen kalçasını doğru adımda döndürür: hangi hızla dönerse dönsün bacakları birbirine değmez.
func test_legs_stay_apart_when_dodging() -> void:
	var views: Array[ThiefView] = []
	for height: float in [0.5, 0.7, 1.85, 4.4]:
		for running: bool in [false, true]:
			for frames_each: int in [25, 40, 55, 70]:
				var view := _thief(height, Vector3(views.size() % 8 * 60.0, 0.0, views.size() / 8 * 60.0))
				view.set_meta(&"turns", frames_each)
				(view.get_parent() as PlayerBody).wants_run = running
				views.append(view)
	var least := PackedFloat32Array()
	least.resize(views.size())
	least.fill(INF)
	for i in 20:
		await _drive(views)  # doğduğu yerde ayaklarını yerleştirsin
	for frame in 300:
		for view in views:
			(view.get_parent() as PlayerBody).move_input = Vector2(1 if (frame / int(view.get_meta(&"turns"))) % 2 else -1, 0)
		await _drive(views)
		for n in views.size():
			least[n] = minf(least[n], _between_legs(views[n]))
	for n in views.size():
		var body := views[n].get_parent() as PlayerBody
		check("%.2f m, %s %d karede bir dönerken: bacakların arası %.2f m" % [body.height, "koşup" if body.wants_run else "yürüyüp",
				views[n].get_meta(&"turns"), least[n]], least[n] > 0.09)

## Hangi yönden hangi yöne geçerse geçsin bacakları iç içe girmez: her yön çifti, yürürken ve koşarken.
func test_legs_stay_apart_when_changing_course() -> void:
	const EACH := 45  # kare
	for running: bool in [false, true]:
		var views: Array[ThiefView] = []
		for from in 8:
			for to in 8:
				var view := _thief(1.85, Vector3(from * 40.0, 0.0, to * 40.0))
				(view.get_parent() as PlayerBody).wants_run = running
				views.append(view)
		var touching := PackedInt32Array()
		touching.resize(views.size())
		for frame in EACH * 2:
			for n in views.size():
				(views[n].get_parent() as PlayerBody).move_input = Vector2.UP.rotated((n / 8 if frame < EACH else n % 8) * PI / 4.0)
			await _drive(views)
			for n in views.size():
				if frame >= EACH and _between_legs(views[n]) < 0.06:
					touching[n] += 1
		for n in views.size():
			check("%s %d dereceden %d dereceye geçerken: bacaklar %d kare iç içe" % ["koşup" if running else "yürüyüp", n / 8 * 45, n % 8 * 45, touching[n]],
					touching[n] <= 3)
			views[n].get_parent().free()

## İki bacağın en yakın yeri, 1,00 kalınlıktaki bedene göre (m). Bacaklar 0,14-0,17 kalındır; 0,09'un altında iç içe geçer.
func _between_legs(view: HumanView) -> float:
	var at := view.rig.at
	var least := INF
	for left: int in [HumanRig.L_UPPER_LEG, HumanRig.L_LOWER_LEG]:
		for right: int in [HumanRig.L_UPPER_LEG + 3, HumanRig.L_LOWER_LEG + 3]:
			var near_points := Geometry3D.get_closest_points_between_segments(at[left], at[left + 1], at[right], at[right + 1])
			least = minf(least, near_points[0].distance_to(near_points[1]))
	return least / view.girth

## En hızlı harekette bile kol bir karede öbür yana geçmez.
func test_arms_never_flip() -> void:
	for clip: StringName in [&"throw", &"shoved", &"panic", &"middle_finger", &"come_on", &"slow_clap"]:
		var view := _thief(1.85)
		var views: Array[ThiefView] = [view]
		for i in 10:
			await _drive(views)
		view.clips.play(clip)
		var before := view.rig.turn.duplicate()
		var fastest := 0.0
		for i in 60:
			await _drive(views)
			for side in 2:
				for bone in 3:
					var arm := HumanRig.L_UPPER_ARM + side * 4 + bone
					fastest = maxf(fastest, rad_to_deg(before[arm].angle_to(view.rig.turn[arm])))
			before = view.rig.turn.duplicate()
		check("%s: kol bir karede %.0f derece döndü" % [clip, fastest], fastest < 75.0)
		view.get_parent().free()

## Sessiz yürüyen parmak ucuna kalkar ve omuzlarını kısar; boyu kısalmaz.
func test_sneaks_on_tiptoe() -> void:
	for height: float in [0.5, 1.85, 4.4]:
		var view := _thief(height)
		var views: Array[ThiefView] = [view]
		var body: PlayerBody = view.get_parent()
		for i in 20:
			await _drive(views)
		var stood := view.rig.head_top(BodyStretch.head_height(height)).y
		for walking: bool in [false, true]:
			body.wants_sneak = true
			body.move_input = Vector2(0, -1) if walking else Vector2.ZERO
			for i in 30:
				await _drive(views)
			var lowest := INF
			var head := INF
			for i in 60:
				await _drive(views)
				head = minf(head, view.rig.head_top(BodyStretch.head_height(height)).y)
				for side in 2:
					lowest = minf(lowest, view.rig.at[HumanRig.L_FOOT + side * 3].y / view.rig.ankle_height)
			check("%.2f m, yürüyor %s: topuğu kalkık (%.2f)" % [height, walking, lowest], lowest > 1.1)
			check("%.2f m, yürüyor %s: başı %.2f m, ayakta %.2f m" % [height, walking, head, stood], head > stood * 0.94)
			equal("%.2f m: gövdesi kısalmadı" % height, body.body_height, height)
		body.wants_sneak = false
		body.move_input = Vector2.ZERO
		for i in 60:
			await _drive(views)
		equal("%.2f m: tuşu bırakınca tabanına basar" % height, view.sneak, 0.0)
		body.free()
