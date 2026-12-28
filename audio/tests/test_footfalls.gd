extends TestCase
## Hareketli modeli olanın ayak sesi, ayağının yere değdiği anda çıkar.

const PLAYER := preload("res://animation/thief_player.tscn")
const LATE := 3               # fizik karesi, basışla ses arasında en çok

var audio: GameAudio
var body: PlayerBody
var heard: Array[int] = []    # seslerin fizik karesi
var volumes: Array[float] = []
var landed: Array[int] = []   # basışların fizik karesi

func before_each() -> void:
	var ground := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(200, 1, 200)
	shape.shape = box
	shape.position.y = -0.5
	ground.add_child(shape)
	add_child(ground)
	audio = preload("res://audio/game_audio.tscn").instantiate()
	add_child(audio)
	(audio.get_node("%Sfx") as Sfx).played.connect(func(cue: StringName, _at: Vector3, volume: float, _pitch: float) -> void:
		if cue == &"step/stone":
			heard.append(Engine.get_physics_frames())
			volumes.append(volume))

func after_each() -> void:
	for child in get_children():
		child.queue_free()
	await frames(2)

func _spawn(height: float) -> void:
	if body:
		body.free()
	body = PLAYER.instantiate()
	body.reset_height(height)
	body.body_height = height
	add_child(body)
	(body.get_node("ThiefView") as ThiefView).foot_down.connect(func(_side: int, _at: Vector3) -> void: landed.append(Engine.get_physics_frames()))
	await frames(10)
	_forget()

func _forget() -> void:
	heard.clear()
	volumes.clear()
	landed.clear()

func test_steps_are_heard_when_feet_land() -> void:
	var count := {}
	var heights: Array[float] = [Tuning.HEIGHT_MIN, Tuning.HEIGHT_SMALL, Tuning.HEIGHT_BASE, Tuning.HEIGHT_TALL, Tuning.HEIGHT_MAX]
	for height in heights:
		await _spawn(height)
		body.move_input = Vector2(0, -1)
		await frames(420 if height > Tuning.HEIGHT_TALL else 240)
		count[height] = landed.size()
		check("%.2f m: %d basış, %d ses" % [height, landed.size(), heard.size()], heard.size() >= 4 and heard.size() <= landed.size())
		for at in heard:
			check("%.2f m: ses basışla aynı anda" % height, landed.any(func(l: int) -> bool: return at - l >= 0 and at - l <= LATE))
		# Sessiz geçen basış ancak bir öncekinin sesine çok yakın olandır; en sondaki henüz çalmamış olabilir.
		var unheard := landed.filter(func(l: int) -> bool:
			return not heard.any(func(at: int) -> bool: return at - l <= LATE and l - at <= Strides.MIN_GAP))
		check("%.2f m: sessiz geçen basış %s" % [height, unheard], unheard.size() <= 1)
		var busiest := 0
		for at in heard:
			busiest = maxi(busiest, heard.filter(func(other: int) -> bool: return other >= at and other < at + 60).size())
		check("%.2f m: saniyede en çok %d ses, tıpırtı uğultuya dönmez" % [height, busiest], busiest <= 10)
	for i in range(1, heights.size()):
		check("%.2f m, %.2f m'den seyrek basar: %s" % [heights[i], heights[i - 1], count], count[heights[i]] < count[heights[i - 1]])

func test_first_crouched_step_is_already_quiet() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	body.move_input = Vector2(0, -1)
	body.wants_run = true
	await frames(90)
	var running := volumes.back() as float
	body.wants_run = false
	body.wants_crouch = true
	await frames(30)
	_forget()
	await frames(90)
	check("çömelince adım duyulur", not volumes.is_empty())
	check("ilk adımdan kısık", volumes.all(func(v: float) -> bool: return v < running - 6.0))

func test_standing_is_silent_and_landing_is_heard() -> void:
	await _spawn(Tuning.HEIGHT_BASE)
	for i in 40:
		body.rotation.y += 0.15
		await frames(1)
	equal("olduğu yerde dönmek ses çıkarmaz", heard.size(), 0)
	body.wants_jump = true
	await frames(2)
	body.wants_jump = false
	await frames(70)
	equal("zıplayınca bir iniş sesi", heard.size(), 1)
