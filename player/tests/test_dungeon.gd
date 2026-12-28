extends TestCase
## Çalıştırma: tests/run.sh test_dungeon
## On şatonun zindanında gerçek kapı ve duvarlarla: yakalanan dev hücreye sığar, cüce dışarı sızamaz.

const SPEEDUP := 20

var stage: HeistStage

func before_each() -> void:
	Engine.time_scale = SPEEDUP
	Engine.physics_ticks_per_second = 60 * SPEEDUP
	Engine.max_physics_steps_per_frame = 8 * SPEEDUP

func after_each() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8

func _embedded(p: PlayerBody) -> bool:
	var probe := CylinderShape3D.new()
	probe.radius = p._shape.radius - 0.03
	probe.height = p.body_height - 0.06
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.transform.origin = p.global_position + Vector3.UP * p.body_height * 0.5
	query.collision_mask = BodyTuning.SOLID
	return not p.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

func _check_castle(day: int) -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open(CastleList.PATHS[day - 1], day)
	var cell := stage.level.markers(LevelMarker.Kind.CELL)[0]
	var start := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position
	var floor_y := cell.global_position.y
	var name := "%d. şato" % day

	# Dört arkadaşının boyunu almış dev ile kapıdan çömelerek geçebilen en uzun oyuncu yakalanır.
	var top := floorf(floor_y / LevelLayout.STOREY) * LevelLayout.STOREY + LevelLayout.CEILING
	for height: float in [Tuning.HEIGHT_MAX, 4.8]:
		var giant := stage.player(1, start + Vector3(0, 30, 0))
		giant.reset_height(height)
		giant.body_height = height
		giant.movement_enabled = false
		await frames(2)
		giant.movement_enabled = true
		EventBus.player_caught.emit(1)
		var head := giant.global_position.y + giant.body_height
		check("%s: %.2f m hücreye konduğu anda başı tavanda (%.2f m)" % [name, height, head], head < top)
		await frames(60)
		check("%s: %.2f m hücrede yerde durmuyor %s" % [name, height, giant.global_position],
				giant.is_on_floor() and absf(giant.global_position.y - floor_y) < 0.1 and not _embedded(giant))
		check("%s: %.2f m hücrenin dışında" % [name, height], stage.level.room_at(giant.global_position) == cell.room)
		check("%s: %.2f m sığdığı kadar uzamadı (%.2f m)" % [name, height, giant.body_height],
				giant.body_height > 3.5 and giant.global_position.y + giant.body_height < top)
		giant.free()
		stage.interaction.jail.clear()

	# Cüce her yöne koşar, çömelir, zıplar; hücreden çıkamaz.
	var dwarf := stage.player(1, start)
	dwarf.reset_height(Tuning.HEIGHT_MIN)
	dwarf.body_height = Tuning.HEIGHT_MIN
	await frames(2)
	EventBus.player_caught.emit(1)
	await frames(10)
	var home := dwarf.global_position
	check("%s: cüce hücreye konmadı" % name, stage.level.room_at(home) == cell.room)
	var leaks: Array[String] = []
	var roamed := 0
	for turn in 24:
		dwarf.teleport(home)
		dwarf.rotation.y = turn * TAU / 12.0 + 0.13
		dwarf.move_input = Vector2(0, -1)
		dwarf.wants_run = true
		dwarf.wants_crouch = turn >= 12
		for i in 150:
			await get_tree().physics_frame
			dwarf.wants_jump = not dwarf.wants_crouch and i % 20 < 2
			# Duvara dayanınca boyunca kayar: köşeleri ve kapı aralığını da böyle yoklar.
			if i == 75:
				dwarf.rotation.y += PI / 3.0
		if dwarf.global_position.distance_to(home) > 0.5:
			roamed += 1
		if stage.level.room_at(dwarf.global_position) != cell.room or dwarf.global_position.y < floor_y - 0.1:
			leaks.append("%d: %s" % [turn, dwarf.global_position])
	check("%s: cüce hücrede dolaşamadı (%d yön)" % [name, roamed], roamed >= 18)
	check("%s: cüce hücreden sızdı %s" % [name, leaks], leaks.is_empty())
	stage.free()

func test_castles_1_to_5() -> void:
	for day in range(1, 6):
		await _check_castle(day)

func test_castles_6_to_10() -> void:
	for day in range(6, 11):
		await _check_castle(day)
