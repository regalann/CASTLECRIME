class_name HumanView
extends Node3D
## İki ayaklı bir karakterin görüntüsü: hırsızın ve şato sahibinin ortak hareketi.
## Bir gövdenin (önü -Z, başlangıcı ayak altı) çocuğu olarak durur ve onu izler.
## Yürüyüş, koşu, çömelme ve durma yalnızca gövdenin yer değişiminden çıkar; hız bildirmek gerekmez.
## Üstüne kısa hareketler (PoseClip) biner: clips.play() bir kez, clips.hold() ve clips.release() sürekli olanlar için.

## Ayak yere değdi. side: 0 sol, 1 sağ. Adım sesi bununla çalınırsa görüntüyle tam denk gelir.
signal foot_down(side: int, position: Vector3)

const MODEL_LAYER_MASK := 1   # ayağın bastığı çarpışma katmanı: dünya
const LEGS_TURN := 0.84       # yan giderken bacaklar yolun bu kadarına döner; kalanı yana açılmadır
const TURN_LATER := 0.45      # sn, yönü birden tersine dönünce kalça bu kadar bekler
const ANKLE_UP := 32.0        # derece, ayak ucunun baldıra doğru kalkabildiği
const ANKLE_DOWN := 52.0      # derece, parmak ucuna kalkarken bileğin açılabildiği
const TIPTOE := 26.0          # derece, sessiz yürüyenin topuğu hep bu kadar kalkıktır
const HEEL_UP := 1.05         # radyan, geride kalan ayağın topuğu en çok bu kadar kalkar
const TOE_IN := deg_to_rad(12.0)  # ayak içe, öbür bacağa doğru en çok bu kadar döner; diz de onunla gider
const ANKLE_ASIDE := 28.0     # derece, bileğin yana yatabildiği
const CLOSEST_ANKLE := 0.27   # bacak boyu cinsinden; diz bu yakınlıkta 149 derece bükülüdür
const KNEES_APART := 0.135     # m, bacaklar bundan çok yaklaşınca dizler dışa açılır
const MOST_KNEES_OUT := 0.8    # radyan
const HIPS_SHARE := 0.70      # o dönüşün kalçadan gelen payı; kalanı uyluktandır

var rig: HumanRig
var motion: BodyMotion
var pose := PackedVector3Array()
var face: FaceParts
var stepper := Stepper.new()
var clips := ClipPlayer.new(HumanClips.find)

## -1 en kısa, 0 normal, 1 en uzun. Ağırlık hissi buna bağlıdır.
var bulk := 0.0
## Devleşme (0-1): 2,70 m'den sonra her adım daha ağır, gövde daha çok yalpalar.
var giant := 0.0
## Elin ve ayağın normal boya göre büyüklüğü (BodyStretch.girth); ayak açıklığı ve basış buna uyar.
var girth := 1.0
## Gövdenin, dik duruşun kaçta kaçı kadar eğildiği (0: dik, 0,4: çömelmiş).
var crouch := 0.0
## Parmak ucunda, sessizce yürüme (0-1). Boyu kısalmaz; yalnızca omuzları kısılır, topukları kalkar.
var sneak := 0.0
## Titreme (0-1): korku, aktarımda zorlanma.
var tremble := 0.0
## Bakılan yer (dünya). look_weight 0 ise önüne bakar.
var look_point := Vector3.ZERO
var look_weight := 0.0
## Karakterin yürüme hızı; koşu bunun üstünde başlar.
var walk_speed := 3.2
var foot_spread := 0.10
## Ayakların fazladan açılması, bacak boyu cinsinden.
var stance := 0.0

var _body: Node3D
var _model: Node3D
var _skeleton: Skeleton3D
var _clock := 0.0
var _grounded := true
var _air := 0.0            # 0 yerde, 1 havada
var _fall_speed := 0.0
var _sway := Spring.new(3.0, 0.45)
var _lean := Vector3.ZERO  # yumuşatılmış ivme, gövdeye göre (m/sn²)
var _squash := Spring.new(3.0, 0.5)
var _look_now := Vector2.ZERO
var _look_blend := 0.0
var _blink_in := 2.0
var _moving := 0.0
var _running := 0.0
var _forward := 1.0
var _legs_yaw := 0.0       # bacakların gövdeye göre dönüşü
var _paused := 1.0         # sn, durduğundan beri
var _turned_back := 0.0    # sn, birden ters yöne gideli
var _knees_out := 0.0      # radyan, bacakları birbirine değmesin diye dizlerin dışa dönüşü
var _feet_apart := Vector3.ZERO  # önceki karede sağ ayaktan sola
var _backing := false      # geri geri gidiyor
var _stride := 1.0         # adımın bacakların baktığı yöne göre yönü: 1 ileri, -1 geri
var _seed := 0.0
var _hips_y := -1.0

func _ready() -> void:
	top_level = true
	_body = get_parent() as Node3D
	if _body == null:
		_body = BodyMotion.stand_in(self)
	motion = BodyMotion.new(_body)
	_seed = fmod(float(get_instance_id() % 9973) * 0.618, 100.0)
	stepper.foot_down.connect(_on_foot_down)

## Alt sınıf modelini verir; iskelet ve ayaklar kurulur.
func _set_model(scene: PackedScene) -> void:
	_model = scene.instantiate() as Node3D
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D")[0] as Skeleton3D
	rig = HumanRig.new(_skeleton)
	pose = HumanPose.standing()
	stepper.feet.clear()
	stepper.add_foot(Vector3(foot_spread, 0.0, 0.0), 0.0)
	stepper.add_foot(Vector3(-foot_spread, 0.0, 0.0), 0.5)
	stepper.feet[0].twist.x = -TOE_IN
	stepper.feet[1].twist.y = TOE_IN
	stepper.ground_at = _ground_height

## Devin her basışında gövdesi çöker.
func _on_foot_down(side: int, at: Vector3) -> void:
	_squash.kick(Vector3.DOWN * giant * 0.35)
	foot_down.emit(side, at)

func _physics_process(delta: float) -> void:
	_grounded = _is_grounded()
	motion.sample(delta, _grounded)

func _process(delta: float) -> void:
	animate(delta)

# --- Dışarıdan çağrılanlar ---

func look_at_point(point: Vector3) -> void:
	look_point = point
	look_weight = 1.0

func look_ahead() -> void:
	look_weight = 0.0

## Kemiğe takılacak eşya için bağlantı noktası (şapka, fener, taşınan küçük eşya).
func bone_socket(bone: StringName) -> BoneAttachment3D:
	for child in _skeleton.get_children():
		if child is BoneAttachment3D and child.bone_name == bone and child != face:
			return child
	var socket := BoneAttachment3D.new()
	socket.name = "%sSocket" % bone
	_skeleton.add_child(socket)
	socket.bone_name = bone
	return socket

# --- Alt sınıfların doldurduğu yerler ---

func _is_grounded() -> bool:
	return _body.is_grounded() if _body.has_method(&"is_grounded") else true

## Duruş kurulduktan sonra, kemiklere yazılmadan önce.
func _shape_pose(_delta: float) -> void:
	pass

## Kısa hareketler duruşa işlendikten sonra: onların üstüne yazılması gerekenler.
func _after_clips() -> void:
	pass

## Ellerin dünyadaki hedefleri; gövde çözüldükten sonra, kollar çözülmeden önce.
func _place_hands(_delta: float) -> void:
	pass

## Kemikler yazıldıktan sonra: elde duran eşyanın yeri gibi.
func _after_solve() -> void:
	pass

## Modelin gövdeye göre ek yer değişimi (yatakta yatmak, birinci şahıs).
func _place_root(root: Transform3D) -> Transform3D:
	return root

## Başın tepesinin yerden yüksekliği, dik dururken.
func _standing_height() -> float:
	return 1.98

func _head_height() -> float:
	return 0.42

## Bakışın çıktığı yer, model uzayında.
func _eye_at() -> Vector3:
	return Vector3.UP * (_standing_height() - 0.2)

# --- Bir çizim karesi ---

func animate(delta: float) -> void:
	_clock += delta
	motion.update(delta)
	global_transform = _place_root(motion.root)
	if motion.jumped:
		motion.jumped = false
		stepper.reset(motion.root)
		_sway.reset()
		_squash.reset()
		_hips_y = -1.0
	_step(delta)
	_base_pose(delta)
	_air_pose(delta)
	_shape_pose(delta)
	clips.apply(delta, pose)
	_after_clips()
	_look(delta)
	_solve(delta)

func _step(delta: float) -> void:
	var leg := rig.leg_length
	var local := motion.local_velocity()
	local.y = 0.0
	var speed := local.length()
	_moving = move_toward(_moving, smoothstep(0.1, 0.8, speed / walk_speed), delta * 8.0)
	_running = move_toward(_running, smoothstep(1.1, 1.5, speed / walk_speed) * (1.0 - minf(crouch * 4.0, 1.0)), delta * 6.0)
	var walking := speed > 0.12 * walk_speed and _air < 0.5
	_turn_legs(local, speed if walking else 0.0, delta)
	if speed > 0.1:
		_forward = lerpf(_forward, local.z / speed, 1.0 - exp(-12.0 * delta))
		_stride = lerpf(_stride, local.dot(Vector3(sin(_legs_yaw), 0.0, cos(_legs_yaw))) / speed, 1.0 - exp(-12.0 * delta))
	stepper.reach = leg * 0.95
	stepper.stretch = leg * 0.69
	stepper.step_time = lerpf(0.16, 0.34, (bulk + 1.0) * 0.5) + giant * 0.3
	var spread := foot_spread * girth * (1.15 + maxf(bulk, 0.0) * 0.4) + leg * (crouch * 0.25 + stance)
	stepper.slack = minf(leg * 0.16, spread * 0.85)
	stepper.feet[0].home = Vector3(cos(_legs_yaw), 0.0, -sin(_legs_yaw)) * spread
	stepper.feet[1].home = -stepper.feet[0].home
	stepper.apart = spread * 1.9
	stepper.heading = _legs_yaw
	var bent_leg := leg * (1.0 - crouch)
	var share := StrideRules.ground_share_at(speed, bent_leg)
	var frequency := StrideRules.frequency(speed, bent_leg) if walking else 0.0
	if _air >= 0.5:
		for side in 2:
			var ankle := HumanRig.L_FOOT + side * 3
			stepper.land(side, motion.root * rig.at[ankle], motion.root.basis.get_euler().y + _legs_yaw)
	stepper.update(delta, motion.root, motion.velocity, motion.yaw_rate, frequency, share)

## İnsan yan yan koşmaz: göğsü baktığı yerde kalır, kalçası ve bacakları gittiği yöne döner. Dönmezse adımlar
## yana atılır ve bacaklar birbirinin içinden geçer. Birden ters yöne giden önce geri geri basar, sonra döner.
## Arkaya giderken bacaklar yolun tersine bakar, geri geri basar.
func _turn_legs(local: Vector3, speed: float, delta: float) -> void:
	_paused = 0.0 if speed > 0.0 else _paused + delta
	var goal := _legs_yaw if _paused < 0.12 else 0.0  # yön değiştirirken bir an durur, o arada kalça geri dönmez
	if speed > 0.0:
		var way := atan2(local.x, local.z)
		_backing = absf(way) > deg_to_rad(100.0 if _backing else 112.0)
		goal = way * LEGS_TURN
		var behind := wrapf(way + PI, -PI, PI) * LEGS_TURN
		if _backing:
			goal = behind
		elif absf(goal - _legs_yaw) > 1.7 and absf(behind - _legs_yaw) < 1.2:
			_turned_back += delta
			# Fren yapan yeniden yön değiştirebilir; kalçası ancak yoluna girince döner.
			var braking := motion.acceleration.dot(motion.velocity) < -speed
			if _turned_back < TURN_LATER or braking or not (_legs_part((goal + _legs_yaw) * 0.5) or _turned_back > TURN_LATER * 4.0):
				goal = behind
		else:
			_turned_back = 0.0
	_legs_yaw = lerpf(_legs_yaw, goal, 1.0 - exp(-18.0 * delta))
	stepper.turning = goal - _legs_yaw
	_feet_apart = stepper.feet[0].at - stepper.feet[1].at

## Kalça o yöne dönükken sol ayak solda mı ve açılıyor mu? Tersine dönen kalça bu adımda dönerse bacaklar dolanmaz.
func _legs_part(yaw: float) -> bool:
	var left := motion.root.basis * Vector3(cos(yaw), 0.0, -sin(yaw))
	var apart := (stepper.feet[0].at - stepper.feet[1].at).dot(left)
	var early := maxf(stepper.feet[0].swing, stepper.feet[1].swing) < 0.7  # basacağı yere dönmeye vakti var
	return early and apart > rig.leg_length * 0.12 and apart > _feet_apart.dot(left)

## Bacağın öne (1) ve arkaya (-1) salınımı, yere basma payı ne olursa olsun yumuşak.
func _leg_phase(offset: float) -> float:
	var phase := fposmod(stepper.cycle + offset, 1.0)
	var share := StrideRules.ground_share_at(Vector2(motion.velocity.x, motion.velocity.z).length(), rig.leg_length)
	if phase < share:
		return PI * phase / share
	return PI + PI * (phase - share) / (1.0 - share)

func _base_pose(delta: float) -> void:
	pose = HumanPose.standing()
	var tall := maxf(bulk, 0.0)
	var short := maxf(-bulk, 0.0)
	var breath := sin((_clock + _seed) * TAU * lerpf(0.36, 0.20, (bulk + 1.0) * 0.5))
	var idle := 1.0 - _moving
	# Ağırlığını bir ayaktan öbürüne verir.
	var lean := smoothstep(-0.35, 0.35, sin((_clock + _seed) * 0.9) + 0.6 * sin((_clock + _seed) * 0.37)) * 2.0 - 1.0
	lean *= idle * (1.0 - short * 0.6)
	var stride := _leg_phase(0.0)
	var ahead := cos(stride)      # sol bacak önde: 1
	var weight_on := sin(stride)  # ağırlık sol ayakta: 1
	var bounce := -cos(2.0 * TAU * (stepper.cycle - 0.25))
	var forward := _forward * _moving

	# Kalça: salınım, sekme, uzunlarda belirgin yalpalama
	var waddle := _moving * (0.05 + tall * 0.05 + short * 0.05 + giant * 0.03) * (1.0 - _running * 0.6)
	pose[HumanPose.HIPS] = Vector3(
			weight_on * waddle * cos(_legs_yaw) + lean * 0.055,
			bounce * _moving * lerpf(0.012, 0.055, _running) + breath * 0.004 * idle - absf(lean) * 0.012 * idle - 0.012,
			-weight_on * waddle * sin(_legs_yaw))
	var roll := Vector3(sin(_legs_yaw), 0.0, cos(_legs_yaw)) \
			* (weight_on * _moving * (3.5 + tall * 3.5 + short * 4.0 + giant * 2.0))
	var twist := ahead * _moving * lerpf(7.0, 11.0, _running) * _stride * cos(_legs_yaw)
	pose[HumanPose.HIPS_TURN] = Vector3(forward * lerpf(2.0, 7.0, _running), -twist, lean * 2.5) + roll
	pose[HumanPose.SPINE] = Vector3(forward * lerpf(1.5, 5.0, _running) + tall * 2.0, twist, -lean * 2.0) - roll * 0.7
	pose[HumanPose.CHEST] = Vector3(
			forward * lerpf(1.0, 5.0, _running) - breath * 1.3 + tall * 5.0 + giant * 7.0 - short * 4.0,
			twist * 0.9, -lean * 1.5) - roll * 0.7
	pose[HumanPose.HEAD] = Vector3(tall * 5.0 - short * 4.0 + bounce * _running * 2.0, 0.0, 0.0) - roll * 0.35

	# Kollar: bacakların tersine; koşarken dirsek kırılır, kısalar kollarını açar, uzunlarınki sarkar.
	for side in 2:
		var swing := (-ahead if side == 0 else ahead) * _moving * _stride
		var hanging := Vector3(
				0.12 + short * 0.20 + absf(swing) * 0.03,
				-0.92 + absf(swing) * 0.10 + short * 0.10 + breath * 0.008,
				0.07 + swing * lerpf(0.42, 0.34, tall))
		var pumping := Vector3(
				0.10 + short * 0.40,
				-0.52 + swing * 0.16 + short * 0.25,
				0.16 + swing * 0.52 * (1.0 - short * 0.35))
		pose[HumanPose.L_HAND + side] = hanging.lerp(pumping, _running)
		pose[HumanPose.L_ELBOW + side] = Vector3(0.35 + short * 0.4, -0.2 * _running, -1.0)
		pose[HumanPose.L_WRIST + side] = Vector3(0.0, 0.0, -8.0 - 10.0 * _running)
		pose[HumanPose.L_SHOULDER + side] = Vector3(0.0, -swing * 6.0, breath * 1.2 - tall * 5.0 + short * 5.0)
		pose[HumanPose.L_FINGERS + side] += Vector3(0.03, 0.04, 0.05) * breath
		HumanPose.put_fingers(pose, side, HumanPose.FIST, _running * 0.85)
	_crouch_pose(bounce, ahead, breath)
	_sneak_pose(ahead, breath)
	_sway_pose(delta)

## Hırsız çömelmesi: gövde öne yatar, baş kalkar, eller göğsün önünde sarkar.
func _crouch_pose(bounce: float, ahead: float, breath: float) -> void:
	if crouch <= 0.0:
		return
	var deep := clampf(crouch / 0.4, 0.0, 1.4)
	var side_step := ahead * _moving
	# Kalça topukların gerisine iner, göğüs öne eğilir: ağırlık ayakların üstünde kalır.
	pose[HumanPose.HIPS] -= Vector3(sin(_legs_yaw * HIPS_SHARE), 0.0, cos(_legs_yaw * HIPS_SHARE)) * (0.24 + 0.10 * _moving) * deep
	pose[HumanPose.HIPS_TURN] += Vector3(6.0, 0.0, 0.0) * deep
	pose[HumanPose.SPINE] += Vector3(30.0, 0.0, 0.0) * deep
	pose[HumanPose.CHEST] += Vector3(24.0, 0.0, 0.0) * deep
	pose[HumanPose.HEAD] += Vector3(8.0 + bounce * _moving * 4.0, side_step * 9.0, 0.0) * deep
	var hold := minf(deep, 1.0)
	for side in 2:
		var swing := (-side_step if side == 0 else side_step)
		HumanPose.blend(pose, HumanPose.L_HAND + side,
				Vector3(-0.02, -0.40 + swing * 0.14 + breath * 0.015, 0.56 + swing * 0.12), hold)
		HumanPose.blend(pose, HumanPose.L_ELBOW + side, Vector3(0.8, -0.7, -0.6), hold)
		HumanPose.blend(pose, HumanPose.L_WRIST + side, Vector3(0.0, 0.0, -55.0 - swing * 15.0), hold)
		# Parmak ucunda yürüyen hırsızın parmakları da piyano çalar gibi oynar.
		var tap := _clock * 7.0 + side * 1.7
		HumanPose.blend(pose, HumanPose.L_FINGERS + side, Vector3(0.30 + 0.16 * sin(tap), 0.36 + 0.16 * sin(tap - 0.9), 0.42 + 0.16 * sin(tap - 1.8)), hold)

## Ayakta sinsi yürüyüş: omuzlar kulaklara çekilir, eller göğsün önünde sarkar, her adımda baş çevreyi yoklar.
func _sneak_pose(ahead: float, breath: float) -> void:
	if sneak <= 0.0:
		return
	var step := ahead * _moving
	pose[HumanPose.HIPS].y -= 0.02 * sneak
	pose[HumanPose.SPINE] += Vector3(5.0, 0.0, 0.0) * sneak
	pose[HumanPose.CHEST] += Vector3(9.0, 0.0, 0.0) * sneak
	pose[HumanPose.HEAD] += Vector3(3.0, step * 8.0 + sin((_clock + _seed) * 1.7) * 7.0 * (1.0 - _moving), 0.0) * sneak
	for side in 2:
		var swing := -step if side == 0 else step
		var tap := _clock * 7.0 + side * 1.7
		pose[HumanPose.L_SHOULDER + side] += Vector3(0.0, -8.0, 13.0) * sneak
		HumanPose.blend(pose, HumanPose.L_HAND + side, Vector3(-0.02, -0.46 + swing * 0.10 + breath * 0.01, 0.52 + swing * 0.10), sneak)
		HumanPose.blend(pose, HumanPose.L_ELBOW + side, Vector3(0.7, -0.8, -0.5), sneak)
		HumanPose.blend(pose, HumanPose.L_WRIST + side, Vector3(0.0, 0.0, -48.0 - swing * 14.0), sneak)
		HumanPose.blend(pose, HumanPose.L_FINGERS + side, Vector3(0.30 + 0.16 * sin(tap), 0.36 + 0.16 * sin(tap - 0.9), 0.42 + 0.16 * sin(tap - 1.8)), sneak)

## Dengesi: hızlanırken gittiği yöne, dururken geriye yatar. Uzunların gövdesi ayrıca geç kalır ve sallanır.
func _sway_pose(delta: float) -> void:
	var tall := maxf(bulk, 0.0)
	_sway.frequency = lerpf(3.4, 1.15, tall) - giant * 0.45
	_sway.damping = lerpf(0.55, 0.28, tall)
	var pushed := motion.root.basis.inverse() * motion.acceleration
	_sway.kick(-Vector3(pushed.x, 0.0, pushed.z).limit_length(40.0) * delta * lerpf(0.10, 0.55, tall))
	var sway := _sway.update(delta).limit_length(0.35)
	_lean = _lean.lerp(Vector3(pushed.x, 0.0, pushed.z).limit_length(14.0) * (1.0 - _air), 1.0 - exp(-10.0 * delta))
	var lean := Vector3(_lean.z, 0.0, -_lean.x) * (1.0 - minf(crouch * 1.5, 0.7))  # derece
	pose[HumanPose.HIPS] -= _lean * 0.005
	pose[HumanPose.HIPS_TURN] += lean * 0.5
	pose[HumanPose.SPINE] += lean * 0.3
	pose[HumanPose.CHEST] += lean * 0.15
	pose[HumanPose.HEAD] += lean * 0.2
	# Dönerken içe yatar.
	var speed := Vector2(motion.velocity.x, motion.velocity.z).length()
	var bank := clampf(motion.yaw_rate * speed * 0.9, -14.0, 14.0) * (0.4 + _running * 0.6)
	var tilt := Vector3(rad_to_deg(sway.z) * 0.9, 0.0, -rad_to_deg(sway.x) * 0.9)
	pose[HumanPose.HIPS_TURN].z -= bank * 0.6
	pose[HumanPose.SPINE] += tilt * 0.45
	pose[HumanPose.CHEST] += tilt * 0.55
	pose[HumanPose.CHEST].z -= bank * 0.4
	pose[HumanPose.HEAD] += tilt * 0.5
	for side in 2:
		var out := 1.0 - 2.0 * side
		pose[HumanPose.L_HAND + side] += Vector3(sway.x * out, 0.0, sway.z) * (0.8 + tall * 0.8)

func _air_pose(delta: float) -> void:
	if _grounded:
		if _air > 0.6 and _fall_speed > 0.8:
			_squash.kick(Vector3.DOWN * minf(_fall_speed, 9.0) * lerpf(0.55, 0.85, (bulk + 1.0) * 0.5))
		_fall_speed = 0.0
	else:
		_fall_speed = maxf(_fall_speed, -motion.velocity.y)
	_air = move_toward(_air, 0.0 if _grounded else 1.0, delta * (14.0 if _grounded else 9.0))
	_squash.frequency = lerpf(3.6, 1.9, (bulk + 1.0) * 0.5)
	var drop := _squash.update(delta).y
	pose[HumanPose.HIPS].y += clampf(drop, -0.45, 0.06)
	pose[HumanPose.SPINE].x += clampf(-drop * 60.0, -5.0, 25.0)
	pose[HumanPose.CHEST].x += clampf(-drop * 40.0, -5.0, 18.0)
	if _air <= 0.0:
		return
	# Sıçrarken bacaklar uzanır, tepede toplanır, inerken yere uzanır. Koşarak atlayanınki öne ve arkaya açılır.
	var rising := clampf(motion.velocity.y / 3.0, -1.0, 1.0)
	var flap := sin(_clock * 26.0) * 0.10 * maxf(-rising, 0.0)
	var leap := _moving * lerpf(0.6, 1.0, _running)
	var tuck := lerpf(-0.74, -0.93, absf(rising))
	pose[HumanPose.FREE].x = _air
	pose[HumanPose.L_FOOT] = Vector3(0.05, tuck + 0.08 * leap, 0.06 + 0.24 * leap)
	pose[HumanPose.R_FOOT] = Vector3(0.05, tuck + 0.03, 0.02 - 0.30 * leap)
	var toes := lerpf(6.0, 34.0, clampf(rising + 0.5, 0.0, 1.0))
	pose[HumanPose.L_ANKLE] = Vector3(toes * (1.0 - leap * 0.7), 0.0, 0.0)
	pose[HumanPose.R_ANKLE] = Vector3(toes + 20.0 * leap, 0.0, 0.0)
	for side in 2:
		HumanPose.blend(pose, HumanPose.L_HAND + side, Vector3(0.72, 0.05 - rising * 0.35 + flap, 0.10), _air)
		HumanPose.blend(pose, HumanPose.L_ELBOW + side, Vector3(0.2, -1.0, -0.4), _air)
		HumanPose.put_fingers(pose, side, HumanPose.FAN, _air)

# --- Bakış ve yüz ---

func _look(delta: float) -> void:
	var want := Vector2.ZERO
	var weight := look_weight * (1.0 - pose[HumanPose.FACE].z)
	if weight > 0.0:
		var way := global_transform.affine_inverse() * look_point - _eye_at()
		var yaw := rad_to_deg(atan2(way.x, way.z))
		var pitch := -rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()))
		if absf(yaw) < 120.0:
			want = Vector2(clampf(pitch, -50.0, 45.0), clampf(yaw, -75.0, 75.0))
	_look_now = _look_now.lerp(want * weight, 1.0 - exp(-lerpf(14.0, 5.0, (bulk + 1.0) * 0.5) * delta))
	pose[HumanPose.HEAD] += Vector3(_look_now.x, _look_now.y, 0.0)
	pose[HumanPose.CHEST].y += _look_now.y * 0.2
	_blink_in -= delta
	if _blink_in < -0.13:
		_blink_in = randf_range(1.6, 5.0)
	if face:
		var shut := pose[HumanPose.FACE].x
		if _blink_in < 0.0:
			shut = maxf(shut, 1.0 - absf(_blink_in + 0.065) / 0.065 * 0.6)
		face.express(shut, pose[HumanPose.FACE].y)

# --- Kemiklere ---

func _solve(delta: float) -> void:
	var leg := rig.leg_length
	var shake := Vector3(sin(_clock * 61.0), sin(_clock * 53.0 + 1.0), sin(_clock * 47.0 + 2.0)) * tremble
	pose[HumanPose.HIPS] += shake * 0.012
	pose[HumanPose.HEAD] += Vector3(shake.z, shake.x, shake.y) * 2.0
	var offset := pose[HumanPose.HIPS] * leg
	var ground := pose[HumanPose.GROUND]
	var hips := Vector3(offset.x, lerpf(rig.hips_height, ground.y * girth, ground.x) + offset.y, offset.z)
	rig.solve_spine(pose, hips)
	rig.turn_hips(_legs_yaw * HIPS_SHARE)
	var free := pose[HumanPose.FREE].x
	if crouch > 0.0:
		# Çömelince baş, gövdenin çarpışma yüksekliğine iner; kalça buna göre yer bulur.
		var top := rig.head_top(_head_height()).y
		var room := _standing_height() * (1.0 - crouch) + offset.y
		var lower := lerpf(0.0, room - top, smoothstep(0.0, 0.08, crouch) * (1.0 - free))
		rig.shift(Vector3.UP * clampf(lower, rig.ankle_height + leg * 0.22 - hips.y, leg * 0.1))
	var ankles := PackedVector3Array([Vector3.ZERO, Vector3.ZERO])
	var soles: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	_place_feet(ankles, soles)
	_keep_in_reach(ankles, soles, free, delta)
	_place_hands(delta)
	for side in 2:
		_solve_leg(side, ankles[side], soles[side], free)
	_knees_out = clampf(_knees_out + clampf(KNEES_APART - _between_legs() / girth, -0.05, 0.05) * 160.0 * delta, 0.0, MOST_KNEES_OUT)
	rig.girth = girth
	rig.settle = 1.0 - exp(-25.0 * delta)
	rig.haste = 34.0 * delta
	rig.solve_arms(pose)
	rig.write()
	rig.fingers.write(pose)
	_after_solve()

## Bacağı insan ekleminin sınırları içinde çözer: diz ayağın baktığı yöne bükülür ve kalçaya yapışmaz,
## bilek yettiğinden çok bükülecekse topuk kalkar.
func _solve_leg(side: int, ankle: Vector3, sole: Quaternion, free: float) -> void:
	var out := 1.0 - 2.0 * side
	var hips := rig.turn[HumanRig.HIPS]
	var joint := rig.hip_joint(side)
	var leg := rig.leg_length
	var up := Vector3.UP * rig.ankle_height
	if free > 0.0:
		var foot_free := pose[HumanPose.L_FOOT + side] * Vector3(out, 1.0, 1.0) * leg
		var ankle_free := pose[HumanPose.L_ANKLE + side] * Vector3(1.0, out, out)
		var loose := joint + hips * foot_free
		loose.y = maxf(loose.y, 0.06)
		ankle = ankle.lerp(loose, free)
		sole = sole.slerp(hips * HumanRig.angles(ankle_free), free)
	var thighs := hips * Quaternion(Vector3.UP, _legs_yaw * (1.0 - HIPS_SHARE))
	var knee := thighs * Vector3(out * (0.12 + crouch * 0.9 + stance * 4.0), 0.0, 1.0)
	var toes := sole * Vector3.BACK
	var before := thighs * Vector3.BACK
	var turned := angle_difference(atan2(before.x, before.z), atan2(toes.x, toes.z))
	knee = knee.rotated(Vector3.UP, clampf(turned, -1.0, 1.0) * 0.5 * (1.0 - free))
	knee = knee.rotated(Vector3.UP, out * _knees_out * (1.0 - free))
	# Kalça öne yatınca bu yön bacağın doğrultusuna yaklaşır ve diz geriye kırılabilir;
	# gövde dikken diz hep öne ve yukarı bakar. Yatan gövdede (uyku, yatak altı) dokunulmaz.
	knee.y = lerpf(knee.y, maxf(knee.y, 0.25), clampf((hips * Vector3.UP).y, 0.0, 1.0))
	knee += pose[HumanPose.L_KNEE + side] * Vector3(out, 1.0, 1.0)
	var ball := Vector3(0.0, 0.0, 0.12 * girth) - up
	for i in 4:
		ankle = _off_the_hip(joint, ankle, leg * CLOSEST_ANKLE, before)
		rig.solve_leg(side, ankle, sole, knee)
		var bend := rig.ankle_bend(side).x
		var over := (bend - clampf(bend, -ANKLE_DOWN, ANKLE_UP)) * (1.0 - free)
		if absf(over) < 1.0:
			break
		var toe := ankle + sole * ball
		sole = sole * Quaternion(Vector3.RIGHT, deg_to_rad(over))
		ankle = toe - sole * ball
	# Bacak yana çok açılınca ayak iç kenarına yatar.
	var aside := rig.ankle_bend(side).y
	var tip := (aside - clampf(aside, -ANKLE_ASIDE, ANKLE_ASIDE)) * out * (1.0 - free)
	if absf(tip) > 1.0:
		rig.turn[HumanRig.L_FOOT + side * 3] = sole * Quaternion(Vector3.BACK, -deg_to_rad(tip))

## İki bacağın en yakın yeri.
func _between_legs() -> float:
	var least := INF
	for left: int in [HumanRig.L_UPPER_LEG, HumanRig.L_LOWER_LEG]:
		for right: int in [HumanRig.L_UPPER_LEG + 3, HumanRig.L_LOWER_LEG + 3]:
			var near := Geometry3D.get_closest_points_between_segments(rig.at[left], rig.at[left + 1], rig.at[right], rig.at[right + 1])
			least = minf(least, near[0].distance_to(near[1]))
	return least

## Bilek kalçaya dizin bükülebildiğinden çok yaklaşmaz; yüksekliğini koruyup öne kayar.
static func _off_the_hip(joint: Vector3, ankle: Vector3, least: float, before: Vector3) -> Vector3:
	var way := ankle - joint
	if way.length() >= least:
		return ankle
	var flat := Vector3(way.x, 0.0, way.z)
	var far := sqrt(maxf(least * least - way.y * way.y, 0.0))
	flat = (flat + Vector3(before.x, 0.0, before.z).normalized() * least * 0.5).normalized() * far
	return Vector3(joint.x + flat.x, ankle.y, joint.z + flat.z)

## Basılı ve havadaki ayakların bilek yeri ve açısı, model uzayında.
func _place_feet(ankles: PackedVector3Array, soles: Array[Quaternion]) -> void:
	var ball := Vector3(0.0, 0.0, 0.12 * girth)
	var heel := Vector3(0.0, 0.0, -0.07 * girth)
	var inverse := motion.root.affine_inverse()
	var root_yaw := motion.root.basis.get_euler().y
	var leg := rig.leg_length
	var up := Vector3.UP * rig.ankle_height
	var low := 1.0 - minf(crouch * 1.6, 0.8)  # çömelince ayak yerden az kalkar: bacağın toplanacak yeri yoktur
	for side in 2:
		var out := 1.0 - 2.0 * side
		var foot := stepper.feet[side]
		var pitch: float
		var lift := 0.0
		if foot.is_down():
			pitch = lerpf(0.0, 48.0, smoothstep(0.5, 1.0, foot.stance)) * maxf(_stride, 0.0)
			pitch -= 16.0 * (1.0 - smoothstep(0.0, 0.18, foot.stance)) * (1.0 - _running) * _stride
			pitch *= _moving
			pitch = lerpf(pitch, maxf(pitch, TIPTOE), sneak)
		else:
			var s := foot.swing
			pitch = lerpf(48.0 + 22.0 * _running, -14.0, smoothstep(0.1, 0.85, s)) * _moving * maxf(_stride, 0.25)
			var arc := sin(PI * pow(s, 0.8))
			lift = arc * leg * (0.13 + _running * 0.26 + maxf(-bulk, 0.0) * 0.05) * low
			lift += arc * leg * 0.09 * sneak
			pitch = lerpf(pitch * low, lerpf(46.0, TIPTOE, s), sneak)
		pitch += minf(crouch * 45.0, 18.0) * _moving
		var yaw := angle_difference(root_yaw, foot.yaw) + deg_to_rad(out * (7.0 + crouch * 35.0))
		var turned := Quaternion(Vector3.UP, yaw)
		var sole := turned * Quaternion(Vector3.RIGHT, deg_to_rad(pitch))
		var pivot := ball if pitch > 0.0 else heel
		ankles[side] = inverse * foot.at + Vector3.UP * lift + turned * pivot + sole * (up - pivot)
		soles[side] = sole

## Kalça, basılı ayakların yetişemeyeceği kadar yüksekte kalmaz. Geride kalan ayağın önce topuğu kalkar.
func _keep_in_reach(ankles: PackedVector3Array, soles: Array[Quaternion], free: float, delta: float) -> void:
	var limit := rig.at[HumanRig.HIPS].y
	var leg := rig.leg_length * 0.992
	for side in 2:
		if not stepper.feet[side].is_down():
			continue
		var joint := rig.hip_joint(side)
		if (soles[side].inverse() * (joint - ankles[side])).z > 0.0:
			_lift_heel(side, joint, leg, ankles, soles)
		var flat := Vector2(joint.x - ankles[side].x, joint.z - ankles[side].z).length()
		var tallest := ankles[side].y + sqrt(maxf(leg * leg - flat * flat, leg * leg * 0.12))
		limit = minf(limit, rig.at[HumanRig.HIPS].y + tallest - joint.y)
	limit = lerpf(limit, rig.at[HumanRig.HIPS].y, free)
	# Ani iniş çıkışlar yumuşatılır; aşağı inerken daha hızlı.
	if _hips_y < 0.0:
		_hips_y = limit
	_hips_y = lerpf(_hips_y, limit, 1.0 - exp(-(38.0 if limit < _hips_y else 24.0) * delta))
	rig.shift(Vector3.UP * (_hips_y - rig.at[HumanRig.HIPS].y))

## Bacağın yetişmesine yetecek kadar parmak ucuna kalkar.
func _lift_heel(side: int, joint: Vector3, leg: float, ankles: PackedVector3Array, soles: Array[Quaternion]) -> void:
	var ball := Vector3(0.0, -rig.ankle_height, 0.12 * girth)
	var toe := ankles[side] + soles[side] * ball
	var flat := soles[side]
	var raised := asin(clampf(-(flat * Vector3.BACK).y, -1.0, 1.0))
	var least := 0.0
	var most := maxf(HEEL_UP - raised, 0.0)
	if ankles[side].distance_to(joint) <= leg:
		return
	for i in 5:
		var half := (least + most) * 0.5
		if (toe - flat * Quaternion(Vector3.RIGHT, half) * ball).distance_to(joint) > leg:
			least = half
		else:
			most = half
	soles[side] = flat * Quaternion(Vector3.RIGHT, most)
	ankles[side] = toe - soles[side] * ball

func _ground_height(at: Vector3) -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return motion.root.origin.y
	var from := Vector3(at.x, motion.root.origin.y + 0.45, at.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.0, MODEL_LAYER_MASK)
	var hit := space.intersect_ray(query)
	return hit.position.y if hit else motion.root.origin.y
