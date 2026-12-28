extends TestCase
## Duvar, kapı ve merdivenlerden gerçek oyuncu gövdesi geçirilir: kim geçer, kim geçemez.

const SPEEDUP := 20
const ACROSS := 3.0

var _world: Node3D

func before_each() -> void:
	Engine.time_scale = SPEEDUP
	Engine.physics_ticks_per_second = 60 * SPEEDUP
	Engine.max_physics_steps_per_frame = 8 * SPEEDUP
	_world = Node3D.new()
	add_child(_world)
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(40, 1, 40)
	ground.position.y = -0.5
	ground.add_child(shape)
	_world.add_child(ground)

func after_each() -> void:
	_world.free()
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8

func _place(key: String, folder := "structure") -> Node3D:
	var model := (load("res://assets/%s/%s.glb" % [folder, key]) as PackedScene).instantiate() as Node3D
	_world.add_child(model)
	return model

func _spawn(height: float, at: Vector3) -> PlayerBody:
	var player := (load("res://player/player.tscn") as PackedScene).instantiate() as PlayerBody
	player.position = at
	_world.add_child(player)
	player.reset_height(height)
	return player

## Oyuncuyu +Z'den -Z'ye yürütür; öbür tarafa vardıysa true.
func _crosses(height: float, crouch := false, x := 0.0) -> bool:
	var player := _spawn(height, Vector3(x, 0, ACROSS))
	player.wants_crouch = crouch
	await frames(40)
	player.move_input = Vector2(0, -1)
	var done := false
	for i in 700:   # dev çömelerek ağır ağır geçer
		await get_tree().physics_frame
		if player.position.z < -ACROSS + 1.0:
			done = true
			break
	player.free()
	return done

func test_doorways() -> void:
	for key: String in ["wall_doorway", "wall_doorway_scaffold", "dungeon_cell_door"]:
		var model := _place(key)
		check("%s kapalıyken geçilmez" % key, not await _crosses(1.85))
		var leaf: String = "cell_door" if key == "dungeon_cell_door" else key + "_door"
		(model.find_child(leaf) as Node3D).rotation.y = -1.6
		await frames(2)
		for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL]:
			check("%s açıkken %.2f m geçer" % [key, height], await _crosses(height))
		check("%s 4,40 m çömelince geçer" % key, await _crosses(4.40, true))
		model.free()

func test_obstacle_doors() -> void:
	for info: Array in [["voice_door_low", {"voice_door_leaf": -1.6}], ["height_gate", {"gate_left": 1.6, "gate_right": -1.6}]]:
		var model := _place(info[0], "obstacles")
		check("%s kapalıyken geçilmez" % info[0], not await _crosses(1.85))
		for leaf: String in info[1]:
			(model.find_child(leaf) as Node3D).rotation.y = info[1][leaf]
		await frames(2)
		for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_TALL]:
			check("%s açıkken %.2f m geçer" % [info[0], height], await _crosses(height))
		check("%s 4,40 m çömelince geçer" % info[0], await _crosses(4.40, true))
		model.free()

func test_crawl_hole_is_for_short_players() -> void:
	_place("wall_crawl")
	check("1,00 m ayakta takılır", not await _crosses(1.0))
	check("1,00 m çömelince geçer", await _crosses(1.0, true))
	check("1,60 m çömelince geçer", await _crosses(1.6, true))
	check("1,85 m çömelse de geçemez", not await _crosses(1.85, true))

func test_gap_is_for_thin_players() -> void:
	_place("wall_gap")
	check("1,00 m geçer", await _crosses(1.0))
	check("1,85 m geçemez", not await _crosses(1.85))
	check("2,70 m geçemez", not await _crosses(2.7))

func test_stairs_climb() -> void:
	for info: Array in [["stairs_2m", 2.0], ["stairs_4m", 4.0]]:
		var model := _place(info[0])
		for height: float in [Tuning.HEIGHT_MIN, Tuning.HEIGHT_BASE, Tuning.HEIGHT_MAX]:
			var player := _spawn(height, Vector3(0, 0, info[1] * 0.75 + 1.0))
			player.move_input = Vector2(0, -1)
			var top := 0.0
			for i in 400:
				await get_tree().physics_frame
				top = maxf(top, player.position.y)
			near("%s üstüne %.2f m çıkar" % [info[0], height], top, info[1], 0.05)
			player.free()
		model.free()
