extends TestCase
## Hırsızın hareketi her boyda tutuyor mu: ayak kaymıyor, yere batmıyor, baş gövdenin boyunda.

const HEIGHTS: Array[float] = [1.0, 1.3, 1.85, 2.3, 2.7]
const PLAYER := preload("res://animation/thief_player.tscn")

var _floor: StaticBody3D

func before_each() -> void:
	_floor = StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = Vector3(200, 1, 200)
	shape.position.y = -0.5
	_floor.add_child(shape)
	add_child(_floor)

func after_each() -> void:
	for child in get_children():
		child.free()

func _thief(height: float) -> PlayerBody:
	var body: PlayerBody = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	add_child(body)
	return body

func _view(body: PlayerBody) -> ThiefView:
	return body.get_node("ThiefView")

func _bone(view: HumanView, bone: int) -> Vector3:
	return view.global_transform * view.rig.at[bone]

func test_planted_feet_do_not_slide() -> void:
	for height in HEIGHTS:
		for run: bool in [false, true]:
			var body := _thief(height)
			var view := _view(body)
			body.move_input = Vector2(0, -1)
			body.wants_run = run
			await frames(60)
			var worst := 0.0
			var steps := [0]
			view.foot_down.connect(func(_side: int, _at: Vector3) -> void: steps[0] += 1)
			var before: Array[Vector3] = [Vector3.INF, Vector3.INF]
			for i in 90:
				await get_tree().physics_frame
				for side in 2:
					var foot := view.stepper.feet[side]
					# Topuk kalkmadan önce bilek olduğu yerde durmalı.
					if foot.is_down() and foot.stance > 0.2 and foot.stance < 0.45:
						var at := _bone(view, HumanRig.L_FOOT + side * 3)
						if before[side] != Vector3.INF:
							worst = maxf(worst, Vector2(at.x - before[side].x, at.z - before[side].z).length())
						before[side] = at
					else:
						before[side] = Vector3.INF
			check("%.2f m, koşu %s: basılı ayak karede %.3f m kaydı" % [height, run, worst], worst < 0.03)
			check("%.2f m, koşu %s: %d adım attı" % [height, run, steps[0]], steps[0] >= 2)
			body.free()

func test_short_steps_faster_than_tall() -> void:
	var speeds: Array[float] = []
	for height: float in [1.0, 1.85, 2.7]:
		var leg := 0.7 * BodyStretch.body_scale(height)
		speeds.append(StrideRules.frequency(Tuning.SPEED_WALK * HeightRules.speed_mult(height), leg))
	check("kısa, normalden sık adım atar", speeds[0] > speeds[1])
	check("uzun, normalden seyrek adım atar", speeds[2] < speeds[1])

func test_head_is_at_body_height() -> void:
	for height in HEIGHTS:
		var body := _thief(height)
		await frames(40)
		near("%.2f m ayakta" % height, _view(body).rig.head_top(BodyStretch.HEAD).y, height, 0.05)
		body.wants_crouch = true
		await frames(60)
		# 1,30 m altında baş ve ayaklar zaten çömelme boyunu doldurur.
		if height > 1.3:
			near("%.2f m çömelmiş" % height, _view(body).rig.head_top(BodyStretch.HEAD).y, body.body_height, 0.08)
		body.free()

## Şato sahibine özel olanlar test_castle_dwellers.gd içinde onun ölçüleriyle denenir.
func test_every_clip_stays_above_floor() -> void:
	const OWNERS: Array[String] = ["sleep", "wake", "lie_down", "search", "chase", "spot", "tired", "peek_low", "peek_high", "catch"]
	const BONES: Array[int] = [HumanRig.L_HAND, HumanRig.R_HAND, HumanRig.L_FOOT, HumanRig.R_FOOT, HumanRig.HEAD, HumanRig.HIPS]
	var methods := HumanClips.new().get_script().get_script_method_list() as Array
	for height: float in [1.0, 1.85, 2.7]:
		var body := _thief(height)
		var view := _view(body)
		await frames(20)
		view.set_process(false)  # kareler aşağıda beklemeden ilerletilir
		for method: Dictionary in methods:
			if method.name.begins_with("_") or method.args.size() > 0 or method.name in OWNERS:
				continue
			view.clips.hold(method.name)
			var lowest := INF
			for i in 80:
				view.animate(0.05)
				for bone in BONES:
					lowest = minf(lowest, view.rig.at[bone].y)
			check("%s, %.2f m: en alçak kemik %.2f" % [method.name, height, lowest], is_finite(lowest) and lowest > 0.0)
			view.clips.release(method.name)
			for i in 20:
				view.animate(0.05)
		body.free()

func test_height_transfer_uses_arms() -> void:
	var giver := _thief(1.85)
	var taker := _thief(1.85)
	taker.peer_id = 2
	taker.position = Vector3(0, 0, -1.5)
	taker.rotation.y = PI
	await frames(10)
	EventBus.height_flow_started.emit(1, 2)
	await frames(30)
	check("veren uzanıyor", _view(giver).clips.is_playing(&"give"))
	check("alan alıyor", _view(taker).clips.is_playing(&"receive"))
	check("verenin eli önünde", _view(giver).rig.at[HumanRig.L_HAND].z > 0.3)
	EventBus.height_changed.emit(1, 1.35)
	EventBus.height_changed.emit(2, 2.35)
	await frames(120)
	near("alanın başı 2,35 m'de", _view(taker).rig.head_top(BodyStretch.HEAD).y, 2.35, 0.08)
	EventBus.height_flow_stopped.emit(1, 2, EventBus.HeightStop.RELEASED)
	await frames(30)
	check("bırakınca biter", not _view(giver).clips.is_playing(&"give") and not _view(taker).clips.is_playing(&"receive"))

func test_receives_until_last_giver_stops() -> void:
	var taker := _thief(1.5)
	for id: int in [2, 3]:
		var giver := _thief(1.85)
		giver.peer_id = id
		giver.position = Vector3(id - 2.5, 0, -1.2)
		EventBus.height_flow_started.emit(id, 1)
	EventBus.height_flow_stopped.emit(2, 1, EventBus.HeightStop.RELEASED)
	check("ikinci arkadaş vermeye devam ediyor", _view(taker).clips.is_playing(&"receive"))
	EventBus.height_flow_stopped.emit(3, 1, EventBus.HeightStop.RELEASED)
	check("son arkadaş da bıraktı", not _view(taker).clips.is_playing(&"receive"))

func test_caught_then_freed() -> void:
	var body := _thief(1.85)
	EventBus.player_caught.emit(1)
	await frames(20)
	check("havada çırpınıyor", _view(body).clips.is_playing(&"caught"))
	await frames(80)
	check("zindan duruşu", _view(body).clips.is_playing(&"jailed"))
	EventBus.player_freed.emit(1)
	await frames(2)
	check("seviniyor", _view(body).clips.is_playing(&"cheer") and not _view(body).clips.is_playing(&"jailed"))

func test_teleport_takes_feet_along() -> void:
	var body := _thief(1.85)
	await frames(10)
	body.teleport(Vector3(30, 0, 12))
	await frames(4)
	for foot in _view(body).stepper.feet:
		check("ayak yeni yerde", foot.at.distance_to(body.global_position) < 0.4)

func test_first_person_hides_head_keeps_shadow() -> void:
	var body := _thief(1.85)
	var camera := Camera3D.new()
	body.add_child(camera)
	camera.make_current()
	await frames(5)
	var view := _view(body)
	var mesh: MeshInstance3D = view.rig.skeleton.get_node("Body")
	equal("asıl gövde yalnız gölge", mesh.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	check("boyun kameranın arkasında", (body.global_transform.affine_inverse() * _bone(view, HumanRig.HEAD)).z > 0.05)
