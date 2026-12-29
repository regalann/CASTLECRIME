class_name PeekView
extends CanvasLayer
## Saklanan oyuncunun kendi ekranında, saklandığı yerin içi: sandığın ağzı, yatağın altı, dolap, perde.
## Yalnızca bu makinedeki oyuncu saklanınca görünür; arayüzün altında, oyunun üstünde durur. Uyanık sahip yaklaştıkça
## duyulan kalp sesiyle birlikte çerçeve de atar, fenerinin ışığı aralığın kenarında onunla birlikte kayar.

## Shader'daki sıra; tabloda olmayan saklanma yeri dolap gibi görünür.
const PLACES: Dictionary[StringName, int] = { &"chest": 0, &"bed": 1, &"wardrobe": 2, &"curtain": 3 }
const SLIDE_TIME := 0.3   # sn
const HEART := &"hide/heartbeat"
const BEATS: Array[float] = [0.0, 0.30]   # sn, vuruşların ses dosyasındaki yeri
const BEAT_FADE := 9.0    # /sn
const LAMP_FAR := 7.0     # m, fener bundan yakındayken kenar ışır
const LAMP_NEAR := 1.2    # m, en çok ışıdığı uzaklık
const LAMP_PACE := 4.0    # /sn

var _frame := ColorRect.new()
var _paint := ShaderMaterial.new()
var _open := 0.0
var _inside := false
var _heart: SoundLoop      # `audio/` saklanınca açar
var _lamp := Vector2.ZERO  # fenerin ekrandaki yeri (ortası 0, ekran boyu 1) ve ışıması

func _ready() -> void:
	layer = -1
	_paint.shader = preload("peek_view.gdshader")
	_paint.set_shader_parameter(&"open", 0.0)
	_frame.material = _paint
	_frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	hide()
	EventBus.hide_entered.connect(_on_entered)
	EventBus.hide_exited.connect(func(_spot: int, peer_id: int) -> void:
		if peer_id == Net.my_id():
			_inside = false)
	# Yeni gün veya oyundan çıkış: kimse saklı değildir.
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _inside = false)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _inside = false)

## Shader'ı derletmek için boş hâliyle bir kez çizilir; ilk saklanışta oyun takılmasın.
func rehearse() -> void:
	set_process(false)
	show()

## Şu an çizilen yer; sayılar PLACES'tedir.
func place() -> int:
	return _paint.get_shader_parameter(&"place")

func _on_entered(spot_id: int, peer_id: int) -> void:
	if peer_id != Net.my_id():
		return
	_inside = true
	var spot := LidEffects.find(get_tree(), spot_id)
	_paint.set_shader_parameter(&"place", PLACES.get(spot.get(&"tag") if spot else &"", PLACES[&"wardrobe"]))

func _process(delta: float) -> void:
	_open = move_toward(_open, float(_inside), delta / SLIDE_TIME)
	visible = _open > 0.0
	if visible:
		_paint.set_shader_parameter(&"open", smoothstep(0.0, 1.0, _open))
		_paint.set_shader_parameter(&"pulse", _pulse())
		_follow_lantern(delta)
		_paint.set_shader_parameter(&"lantern", _lamp)
		_paint.set_shader_parameter(&"aspect", _frame.size.x / maxf(_frame.size.y, 1.0))

## Kalbin o anki vuruşu, 0-1. Sahip uzaktayken hiç, dibindeyken en sert.
func _pulse() -> float:
	if not is_instance_valid(_heart):
		_heart = _find_heart()
	if _heart == null:
		return 0.0
	var now := _heart.get_playback_position()
	var beat := 0.0
	for start in BEATS:
		if now >= start:
			beat = exp((start - now) * BEAT_FADE)
	return beat * _heart.level * _heart.level

func _find_heart() -> SoundLoop:
	for sounds in get_tree().get_nodes_in_group(Sfx.GROUP):
		for loop in sounds.get_children():
			if loop is SoundLoop and (loop as SoundLoop).cue == HEART:
				return loop
	return null

func _follow_lantern(delta: float) -> void:
	var lantern: OwnerLantern = get_tree().get_first_node_in_group(OwnerLantern.GROUP)
	var camera := get_viewport().get_camera_3d()
	var goal := 0.0
	if lantern and camera and lantern.light.is_visible_in_tree():
		var at := lantern.light.global_position
		if not camera.is_position_behind(at) and _is_open(camera, at):
			_lamp.x = (camera.unproject_position(at).x - _frame.size.x * 0.5) / maxf(_frame.size.y, 1.0)
			goal = smoothstep(LAMP_FAR, LAMP_NEAR, camera.global_position.distance_to(at))
	_lamp.y = move_toward(_lamp.y, goal, delta * LAMP_PACE)

## Arada duvar veya kapalı kapı yok. Göz, saklandığı yerin çarpışma kutusunun içindedir; ışın ona takılmaz.
func _is_open(camera: Camera3D, at: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, at, BodyTuning.SOLID)
	return camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
