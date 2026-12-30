extends TestCase
## Öteki şatoların canlıları: her durumda hareket, yere basma, gövdeden durum okuma, saat ve sandık.

const VIEWS := {
	"goose": 6, "penguin": 4, "parrot": 5, "ghost": 5, "soldier": 4, "mimic": 4, "dragon": 4,
}
const DT := 1.0 / 30.0

class Dweller:
	extends Node3D
	var state := 0

func after_each() -> void:
	for child in get_children():
		child.free()

func _view(creature: String, state := 0) -> Node3D:
	var body := Dweller.new()
	body.state = state
	var view := (load("res://animation/%s_view.tscn" % creature) as PackedScene).instantiate() as Node3D
	body.add_child(view)
	add_child(body)
	view.set_process(false)  # ağaca girerken yeniden açılır, bu yüzden sonra
	return view

## Kemik yerleri ve dönüşleri; NaN veya kopmuş kemik burada görünür.
func _bones(view: Node3D) -> PackedVector3Array:
	var skeleton := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var out := PackedVector3Array()
	for bone in skeleton.get_bone_count():
		out.append(skeleton.get_bone_global_pose(bone).origin)
	return out

func test_every_state_moves_and_stays_whole() -> void:
	for creature: String in VIEWS:
		for state: int in VIEWS[creature]:
			var view := _view(creature, state)
			view.call(&"animate", DT)
			var first := _bones(view)
			var moved := 0.0
			var whole := true
			for i in 90:
				view.call(&"animate", DT)
				var now := _bones(view)
				for bone in now.size():
					whole = whole and now[bone].is_finite() and now[bone].length() < 8.0
					moved = maxf(moved, now[bone].distance_to(first[bone]))
			var name_ := "%s %d" % [creature, state]
			check("%s bozulmuyor" % name_, whole)
			if creature == "mimic" and state == MimicView.State.HIDDEN:
				near("saklı sandık kıpırdamıyor", moved, 0.0, 0.0001)
			else:
				check("%s hareketli (%.3f m)" % [name_, moved], moved > 0.004)
			view.get_parent().free()

func test_bird_feet_stay_planted() -> void:
	for creature: String in ["goose", "penguin"]:
		var view := _view(creature, 0) as BirdView
		var body := view.get_parent() as Node3D
		var before := {}
		var slide := 0.0
		var steps := [0]
		view.foot_down.connect(func(_leg: int, _at: Vector3) -> void: steps[0] += 1)
		for i in 120:
			body.position.z -= 1.1 / 60.0
			await get_tree().physics_frame
			view.animate(1.0 / 60.0)
			for leg in 2:
				var foot := view.stepper.feet[leg]
				if foot.is_down() and before.has(leg):
					slide = maxf(slide, foot.at.distance_to(before[leg]))
				before[leg] = foot.at
				if not foot.is_down():
					before.erase(leg)
		near("%s: basılı ayak kaymıyor" % creature, slide, 0.0, 0.001)
		check("%s adım atıyor (%d)" % [creature, steps[0]], steps[0] >= 6)
		body.free()

func test_state_follows_body() -> void:
	var view := _view("goose") as GooseView
	(view.get_parent() as Dweller).state = GooseView.State.CHASING
	view.animate(DT)
	equal("gövdenin durumu", view.state, int(GooseView.State.CHASING))
	check("tıslıyor", view.clips.is_playing(&"goose_threaten"))
	view.honk()
	view.peck()
	view.look_at_point(Vector3(2, 0, 3))
	for i in 40:
		view.animate(DT)
	check("tek seferlik hareketler bitti", not view.clips.is_playing(&"goose_peck"))

func test_goose_beak_reaches_ground() -> void:
	var view := _view("goose", GooseView.State.EATING) as GooseView
	var lowest := INF
	for i in 60:
		view.animate(DT)
		lowest = minf(lowest, view.rig.at[view.rig.beak].y)
	check("gaga yere yakın (%.2f)" % lowest, lowest > 0.05 and lowest < 0.30)

func test_cuckoo_drives_its_clock() -> void:
	var clock := (load("res://assets/obstacles/cuckoo_clock.glb") as PackedScene).instantiate() as Node3D
	var view := (load("res://animation/cuckoo_view.tscn") as PackedScene).instantiate() as CuckooView
	view.set_process(false)
	clock.position = Vector3(4, 0, 2)
	clock.rotation.y = 1.0
	clock.add_child(view)
	add_child(clock)
	var shutter := clock.find_child("shutter", true, false) as Node3D
	for i in 20:
		view.animate(DT)
	near("kapak kapalı", shutter.rotation.x, 0.0, 0.02)
	var inside := clock.to_local(view.global_position)
	view.set_state(CuckooView.State.CALLING)
	for i in 30:
		view.animate(DT)
	var outside := clock.to_local(view.global_position)
	check("kapak açık", shutter.rotation.x < -1.4)
	check("kuş dışarıda (%.2f m)" % (outside.z - inside.z), outside.z - inside.z > 0.45)
	check("saatle aynı yöne bakıyor", view.global_basis.z.dot(clock.global_basis.z) > 0.99)
	view.set_state(CuckooView.State.HIDDEN)
	for i in 60:
		view.animate(DT)
	near("kapak yeniden kapalı", shutter.rotation.x, 0.0, 0.05)

func test_dragon_opens_one_eye() -> void:
	var view := _view("dragon", DragonView.State.STIRRING) as DragonView
	for i in 60:
		view.animate(DT)
	check("sol göz açık", view.pose[DragonPose.FACE].x < 0.3)
	near("sağ göz kapalı", view.face.wink, 1.0, 0.05)
	check("başı kalktı", view.rig.at[DragonRig.HEAD].y > 0.5)
	(view.get_parent() as Dweller).state = DragonView.State.AWAKE
	view.animate(DT)
	check("kükrüyor", view.clips.is_playing(&"roar"))
	for i in 90:
		view.animate(DT)
	check("ayakta", view.rig.at[DragonRig.HIPS].y > 0.95)

func test_portrait_eyes_follow() -> void:
	var frame := (load("res://assets/obstacles/portrait_watcher.glb") as PackedScene).instantiate() as Node3D
	var view := (load("res://animation/portrait_view.tscn") as PackedScene).instantiate() as PortraitView
	frame.add_child(view)
	add_child(frame)
	var eye := frame.find_child("eye_left", true, false) as Node3D
	var rest := eye.position.x
	view.look_at_point(Vector3(5, 1.7, 1))
	await frames(40)
	check("gözler sağındakine kaydı", eye.position.x > rest + 0.03)

func test_castle_picks_the_model() -> void:
	for castle: Dictionary in Castles.LIST:
		var path := CastleLook.OWNER % castle.id
		check("%s kıyafeti var" % castle.id, castle.id == &"cat_castle" or ResourceLoader.exists(path))
		check("%s açılıyor" % castle.id, CastleLook.owner(castle.id) != null)
	equal("4. şatonun kedisi kara", CastleLook.cat(&"portrait_house").resource_path, CastleLook.BLACK_CAT)
	equal("1. şatonun kedisi", CastleLook.cat(&"cat_castle").resource_path, CastleLook.CAT)
	equal("şato yoksa ilk şato", CastleLook.castle_id(self), &"cat_castle")

func test_parrot_stays_on_its_perch() -> void:
	var view := _view("parrot", ParrotView.State.REPEATING) as ParrotView
	var body := view.get_parent() as Node3D
	body.position = Vector3(3, 4, -2)
	body.rotation.y = 0.7
	view.position.y = 1.52
	for i in 30:
		view.animate(DT)
	near("tünek yüksekliği", view.global_position.y, 5.52, 0.001)
	check("gövdesinin yönüne bakıyor", view.global_basis.z.dot(-body.global_basis.z) > 0.999)
	var foot := view.global_transform * view.rig.at[BirdRig.L_FOOT]
	near("ayağı tünekte", foot.y, 5.52, 0.06)
