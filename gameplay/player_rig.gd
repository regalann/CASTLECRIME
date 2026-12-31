class_name PlayerRig
extends Node3D
## Yerel oyuncunun gözü ve elleri: girdiyi okur, birinci şahıs kamerayı taşır, boy verme isteğini gönderir.
## Yalnızca bu makinedeki oyuncunun gövdesine çocuk olarak eklenir (player_rig.tscn).
## Gövdeye yazdıkları: move_input, wants_run, wants_crouch, wants_sneak, wants_jump, holds_jump, rotation.y.
## Gövdeden okudukları: peer_id, height, body_height, velocity, is_on_floor(), eye_height().

const GLIDE_TIME := 0.5     # sn, saklanma yerine girerken ve çıkarken kameranın yolu
const GLIDE_FAR := 3.5      # m, bundan uzağa (zindana) kayarak gidilmez
const NOOK_PITCH := 40.0    # derece, saklanırken başın yukarı ve aşağı dönüşü
const GLANCE := 35.0        # derece; kâğıt masasında imleç ekranın kenarındayken başın o yana dönüşü
const GLANCE_FROM := 0.7    # imlecin ortadan uzaklığı, 1 ekranın kenarı; elindeki kâğıtları seçerken baş dönmez
const SEATED := &"TOAST_EMOTE_SEATED"
const EMOTE_WAIT := 1.5     # sn, yürürken seçilen twerk oyuncunun durmasını en çok bu kadar bekler

## Oyuncunun gözü. Twerkte ekranda outside görünür, göz yine buradadır.
@onready var camera: Camera3D = $Camera
@onready var outside: OutsideCamera = $Outside

## Menü açılınca kapatılır: gövde durur, bakış kilitlenir, aktarım biter.
## Saklanırken kapatma; orada gövdenin movement_enabled alanı yeter, oyuncu etrafına bakabilsin.
var controls_enabled := true:
	set(value):
		controls_enabled = value
		if not value and _body:
			_release_all()

## Saklanırken gözün gövdenin gözünden uzaklığı (dünya, m). Hiding yazar.
var lean := Vector3.ZERO
## Nişan alırken elin titremesi (radyan; x sağa, y yukarı). Interaction yazar. Yalnızca göze eklenir: gövde dönmez,
## sıfırlanınca bakış eski yerindedir.
var sway := Vector2.ZERO

var _body: PlayerBody
var _nook := NAN        # saklanma yerinin baktığı yön; baş bunun iki yanına _nook_turn kadar döner
var _nook_turn := 0.0
var _nook_shows_body := false
var _glide_left := 0.0
var _glide_eye := Vector3.ZERO
var _glide_look := Vector2.ZERO  # kaymaya başlarken bakış: yukarı-aşağı, sağ-sol
var _turn_left := 0.0   # farenin istediği, gövdenin henüz yapmadığı dönüş (radyan)
var _pitch := 0.0
var _eye_from := Vector3.ZERO  # gözün son iki fizik karesindeki yeri
var _eye_to := Vector3.ZERO
var _bob_phase := 0.0
var _bob_weight := 0.0
var _jump_left := 0.0
var _crouch_on := false
var _run_on := false
var _sneak_on := false
var _target := 0        # bakılan, boy verilebilecek arkadaş
var _wants_give := false  # tuşa basıldı, henüz kimseye bağlanmadı
var _giving_to := 0
var _humming := false
var _hidden: Dictionary[int, bool] = {}
var _dizzy_for := 0.0   # sn, kafasına eşya geleli
var _dizzy_left := 0.0  # sn, ayılmasına kalan
var _picker := EmotePicker.new()
var _emote := &""       # host'un kabul ettiği, süren hareket
var _next_emote := &""  # seçildi, host'a henüz sorulmadı
var _next_left := 0.0

func _init() -> void:
	process_priority = -10  # göz, onu okuyan gövdeden önce yerleşir; yoksa eller eşyadan bir kare geri kalır

func _ready() -> void:
	Controls.ensure_actions()
	_body = get_parent() as PlayerBody
	if _body == null:  # sahne tek başına açıldı
		process_mode = PROCESS_MODE_DISABLED
		return
	_eye_to = _eye()
	_eye_from = _eye_to
	EventBus.hide_entered.connect(func(_spot: int, id: int) -> void: _hidden[id] = true)
	EventBus.hide_exited.connect(func(_spot: int, id: int) -> void: _hidden.erase(id))
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.LOBBY:
			_hidden.clear())
	EventBus.player_stunned.connect(func(id: int, _by: int, seconds: float) -> void:
		if id == _body.peer_id:
			_dizzy_for = 0.0
			_dizzy_left = seconds)
	EventBus.player_emoted.connect(func(id: int, emote: StringName) -> void:
		if id == _body.peer_id:
			_set_emote(emote))
	camera.make_current()

func _exit_tree() -> void:
	_stop_giving()
	_set_humming(false)

func _notification(what: int) -> void:
	# Pencere arka plana geçince bırakma olayı gelmez; tuş basılı kalmasın.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _body:
		_release_all()

func look_direction() -> Vector3:
	return -camera.global_basis.z

## Yola çıkarken: şoför kapısına eğilmiş bakış düzelir, başı dönen ayılır.
func look_ahead() -> void:
	_pitch = 0.0
	_dizzy_left = 0.0

## Fare tuşu emote çarkında seçim yapıyor; elindeki eşya fırlamasın.
func takes_click() -> bool:
	return _picker.state == EmotePicker.State.OPEN or _picker.state == EmotePicker.State.DONE

# --- Saklanma yerinin içi ---

## Kamera içeri kayar, dışarı döner; bakış o yönün iki yanına turn kadar (radyan) açılır. Her karede çağrılabilir.
## Kendi gövdemiz içerideyken ve kamera kayarken gizlidir: göz onun dışındadır, sırtımızı görürdük.
## Sandalyede oturan ise kendi ellerini görür (shows_body); kamerası pitch kadar (radyan) eğik başlar.
func tuck_in(facing: float, turn: float, pitch := 0.0, shows_body := false) -> void:
	if not is_nan(_nook):
		return
	_nook = facing
	_nook_turn = turn
	_nook_shows_body = shows_body
	_start_glide()
	_pitch = pitch
	_body.rotation.y = facing
	_body.hide()

func step_out() -> void:
	if is_nan(_nook):
		return
	_nook = NAN
	lean = Vector3.ZERO
	_start_glide()
	_body.hide()

func _start_glide() -> void:
	_glide_left = GLIDE_TIME
	_glide_eye = camera.global_position
	_glide_look = Vector2(_pitch, camera.global_rotation.y)
	_turn_left = 0.0
	_pitch = 0.0

# --- Bakış ve kamera ---

## _input: fare yakalanmışken hareketi hep bakıştır. _unhandled_input olsaydı ekranın ortasındaki
## bir arayüz öğesi (nişan noktası gibi) hareketi yutabilirdi.
func _input(event: InputEvent) -> void:
	if not controls_enabled or event is not InputEventMouseMotion:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_mouse_moved(event.screen_relative)
	else:
		_cursor_moved(event.position)

func _mouse_moved(by: Vector2) -> void:
	if _picker.is_open():
		_picker.move(by)
	else:
		_add_look(by * deg_to_rad(Controls.mouse_sensitivity))

## Kâğıt masasında fare serbesttir: çarkta imlecin üstünde durduğu dilim seçilir, çark kapalıyken imleç
## ekranın kenarına yaklaşınca baş yandaki arkadaşa döner.
func _cursor_moved(to: Vector2) -> void:
	var screen := get_viewport().get_visible_rect()
	var off := to - screen.get_center()
	if _picker.is_open():
		_picker.point_at(off / screen.size.y)
	elif _nook_shows_body and not is_nan(_nook):
		var side := off.x / screen.size.x * 2.0
		var turn := -signf(side) * smoothstep(GLANCE_FROM, 1.0, absf(side)) * deg_to_rad(GLANCE)
		_turn_left = angle_difference(_body.rotation.y, _nook + turn)

func _add_look(turn: Vector2) -> void:
	var up := turn.y if Controls.invert_y else -turn.y
	if outside.is_shown():
		outside.orbit(Vector2(turn.x, up))
		return
	var backlog := deg_to_rad(Tuning.TURN_BACKLOG_MAX)
	_turn_left = clampf(_turn_left - turn.x, -backlog, backlog)
	var limit := deg_to_rad(Tuning.PITCH_LIMIT)
	_pitch = clampf(_pitch + up, -limit, limit)

func _process(delta: float) -> void:
	if controls_enabled:
		var stick := Input.get_vector(Controls.LOOK_LEFT, Controls.LOOK_RIGHT, Controls.LOOK_UP, Controls.LOOK_DOWN)
		if _picker.is_open():
			_picker.push_stick(stick)
		elif stick != Vector2.ZERO:
			_add_look(stick * stick.length() * deg_to_rad(Tuning.GAMEPAD_LOOK_SPEED) * delta)
	var step := LookRules.turn_step(_turn_left, _body.height, delta)
	_turn_left -= step
	_body.rotation.y = wrapf(_body.rotation.y + step, -PI, PI)
	if not is_nan(_nook):
		_body.rotation.y = _nook + clampf(angle_difference(_nook, _body.rotation.y), -_nook_turn, _nook_turn)
		_pitch = clampf(_pitch, -deg_to_rad(NOOK_PITCH), deg_to_rad(NOOK_PITCH))
	# Gövde saniyede 60 kez yer değiştirir. Göz iki kare arasında kaydırılır ki hızlı ekranlarda titremesin.
	var eye := _eye_from.lerp(_eye_to, Engine.get_physics_interpolation_fraction())
	var middle := eye + Vector3.DOWN * (_body.eye_height() - _body.body_height * OutsideCamera.MIDDLE)
	eye += lean
	eye.y += _head_bob(delta)
	var look := Vector2(_pitch, _body.global_rotation.y)
	if _glide_left > 0.0:
		_glide_left = maxf(_glide_left - delta, 0.0) if eye.distance_to(_glide_eye) < GLIDE_FAR else 0.0
		var k := smoothstep(0.0, 1.0, _glide_left / GLIDE_TIME)
		eye = eye.lerp(_glide_eye, k)
		look = Vector2(lerpf(look.x, _glide_look.x, k), lerp_angle(look.y, _glide_look.y, k))
		if _glide_left <= 0.0 and (is_nan(_nook) or _nook_shows_body):
			_body.show()
	camera.fov = Controls.fov
	look += Vector2(sway.y, -sway.x)
	camera.global_transform = Transform3D(Basis.from_euler(Vector3(look.x, look.y, 0.0) + _dizziness(delta)), eye)
	outside.follow(camera, _body, middle, delta)

func _dizziness(delta: float) -> Vector3:
	if _dizzy_left <= 0.0:
		return Vector3.ZERO
	_dizzy_for += delta
	_dizzy_left -= delta
	return LookRules.dizziness(_dizzy_for, maxf(_dizzy_left, 0.0)) * Controls.head_bob_scale

func _head_bob(delta: float) -> float:
	var speed := Vector2(_body.velocity.x, _body.velocity.z).length() if _body.is_on_floor() else 0.0
	_bob_phase = fmod(_bob_phase + speed * delta / LookRules.stride(_body.height), 1.0)
	_bob_weight = move_toward(_bob_weight, clampf(speed / Tuning.SPEED_WALK, 0.0, 1.0), delta * 5.0)
	return sin(_bob_phase * TAU) * LookRules.head_bob(_body.height) * _bob_weight * Controls.head_bob_scale

func _eye() -> Vector3:
	return _body.global_position + Vector3.UP * _body.eye_height()

# --- Girdi ---

func _physics_process(delta: float) -> void:
	_eye_from = _eye_to
	_eye_to = _eye()
	if _eye_from.distance_to(_eye_to) > Tuning.CAMERA_SNAP_DISTANCE:  # ışınlandı
		_eye_from = _eye_to
	if not controls_enabled:
		return
	_body.move_input = Input.get_vector(Controls.MOVE_LEFT, Controls.MOVE_RIGHT, Controls.MOVE_FORWARD, Controls.MOVE_BACK)
	# Saklanan zıplama tuşuyla nefesini tutar; dolaptan yine çömelik çıkar.
	var jumps := Input.is_action_just_pressed(Controls.JUMP) and _body.movement_enabled
	var runs := Input.is_action_just_pressed(Controls.RUN) and _body.movement_enabled
	# Çömelik kalan, zıplama ve koşma tuşuyla doğrulur; yoksa o tuşlar ona hiçbir şey yapmazdı.
	_crouch_on = Controls.crouch_toggles and not (jumps or runs) and _crouch_on != Input.is_action_just_pressed(Controls.CROUCH)
	# Sessiz yürüme ile koşmadan son basılan geçerlidir; ikisi de basılı tutuluyorsa sessiz yürünür.
	var sneaks := Input.is_action_just_pressed(Controls.SNEAK)
	_sneak_on = Controls.sneak_toggles and not runs and _sneak_on != sneaks
	_run_on = Controls.run_toggles and not (_crouch_on or sneaks) and _body.move_input != Vector2.ZERO and _run_on != runs
	_body.wants_run = _run_on if Controls.run_toggles else Input.is_action_pressed(Controls.RUN)
	_body.wants_crouch = _crouch_on if Controls.crouch_toggles else Input.is_action_pressed(Controls.CROUCH)
	_body.wants_sneak = _sneak_on if Controls.sneak_toggles else Input.is_action_pressed(Controls.SNEAK)
	# Yere değmeden ya da doğrulmadan az önce basılan zıplama da sayılır; bir basış bir kez zıplatır.
	if jumps:
		_jump_left = Tuning.JUMP_FROM_CROUCH if _body.is_bent() else Tuning.JUMP_BUFFER
	elif _body.velocity.y > 0.0 and not _body.is_on_floor():
		_jump_left = 0.0
	else:
		_jump_left = maxf(_jump_left - delta, 0.0)
	_body.wants_jump = _jump_left > 0.0
	_body.holds_jump = Input.is_action_pressed(Controls.JUMP)
	if _body.is_stunned():
		_wants_give = false
		_stop_giving()
		_set_target(0)
	else:
		_update_target()
		_update_giving()
	_set_humming(Input.is_action_pressed(Controls.HUM))
	_update_emote(delta)

func _release_all() -> void:
	_stop_giving()
	_set_humming(false)
	_picker.cancel()
	_next_emote = &""
	_wants_give = false
	_turn_left = 0.0
	_jump_left = 0.0
	_run_on = false
	_body.move_input = Vector2.ZERO
	_body.wants_run = false
	_body.wants_sneak = false
	_body.wants_jump = false
	_set_target(0)

## Mikrofonu olmayan da sesle açılan engelleri geçebilsin; sesi ve gürültüsü boyuna göre çıkar.
func _set_humming(on: bool) -> void:
	if on != _humming:
		_humming = on
		EventBus.humming_changed.emit(_body.peer_id, on)

# --- Emote ---

func _update_emote(delta: float) -> void:
	if _emote in Emotes.WHOLE_BODY and _is_leaving():
		_stop_emote()
	var rules := get_tree().get_first_node_in_group(Emoting.GROUP) as Emoting
	if rules == null:  # deneme sahnesi
		return
	var blocker := rules.blocker(_body)
	if Input.is_action_just_pressed(Controls.EMOTE):
		if not blocker:
			_picker.press()
		elif blocker == Emoting.HANDS_FULL:
			EventBus.own_toast_requested.emit(blocker)
	if blocker:
		_picker.cancel()
		_next_emote = &""
	elif _picker.state != EmotePicker.State.IDLE:
		_read_picker(delta)
	if _next_emote:
		_next_left -= delta
		if _next_emote not in Emotes.WHOLE_BODY or (not _is_leaving() and Emoting.stands_still(_body)):
			EventBus.emote_requested.emit(_body.peer_id, _next_emote)
			_next_emote = &""
		elif _next_left <= 0.0:
			_next_emote = &""

func _read_picker(delta: float) -> void:
	if not Input.is_action_pressed(Controls.EMOTE):
		var tapped := _picker.state == EmotePicker.State.PRESSED
		var chosen := _picker.release()
		if tapped and _emote and not Emotes.SECONDS.has(_emote):  # kendiliğinden bitmeyeni dokunuş bitirir
			_stop_emote()
		elif chosen:
			_choose(chosen)
	elif _picker.is_open() and Input.is_action_just_pressed(Controls.USE_ITEM):
		_choose(_picker.click())
	else:
		_picker.hold(delta)

func _choose(emote: StringName) -> void:
	if emote in Emotes.WHOLE_BODY and not _body.movement_enabled:  # kâğıt masasında oturuyor
		EventBus.own_toast_requested.emit(SEATED)
		return
	_next_emote = emote
	_next_left = EMOTE_WAIT

func _is_leaving() -> bool:
	return _body.move_input != Vector2.ZERO or _body.wants_jump

## Host'u beklemez: tuşa basan hemen kendi gözüne döner.
func _stop_emote() -> void:
	_set_emote(&"")
	EventBus.emote_requested.emit(_body.peer_id, &"")

func _set_emote(emote: StringName) -> void:
	_emote = emote
	outside.show_body(emote in Emotes.WHOLE_BODY)

# --- Boy verme ---

func _update_target() -> void:
	var best := 0
	var best_miss := Tuning.TRANSFER_AIM_RADIUS
	if not _hidden.has(_body.peer_id):
		for other in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
			if other == _body or _hidden.has(other.peer_id):
				continue
			var miss := _miss(other)
			if miss <= best_miss and TransferRules.connected(_body, other, Tuning.TRANSFER_RANGE):
				best = other.peer_id
				best_miss = miss
	_set_target(best)

func _set_target(id: int) -> void:
	if id != _target:
		_target = id
		EventBus.height_target_changed.emit(id)

## Bir basış tek aktarım başlatır. Host sınırda ya da uzaklıkta keserse yeniden vermek için yeniden basılır.
## Bırakma isteği, host daha önce kesmiş olsa da gönderilir: gecikmeli bir "durdu" haberi yeni basışa
## denk gelirse tuş bırakıldığı hâlde boy akmaya devam etmesin.
func _update_giving() -> void:
	if Input.is_action_just_pressed(Controls.GIVE_HEIGHT):
		_wants_give = true
	if not Input.is_action_pressed(Controls.GIVE_HEIGHT):
		_wants_give = false
		_stop_giving()
	elif _giving_to != 0 and not _still_aiming():
		_stop_giving()
	elif _wants_give and _target != 0:
		_wants_give = false
		_giving_to = _target
		EventBus.height_give_requested.emit(_body.peer_id, _giving_to)

func _stop_giving() -> void:
	if _giving_to != 0:
		_giving_to = 0
		EventBus.height_give_requested.emit(_body.peer_id, 0)

func _still_aiming() -> bool:
	for other in get_tree().get_nodes_in_group(HeightTransfer.PLAYERS):
		if other.peer_id == _giving_to:
			return _miss(other) <= Tuning.TRANSFER_KEEP_AIM_RADIUS
	return false

func _miss(other: Node3D) -> float:
	return TransferRules.aim_miss(_eye_to, look_direction(), other.global_position, other.body_height)
