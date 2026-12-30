class_name OwnerView
extends HumanView
## Şato sahibinin görüntüsü. Gövdesinin altına konur; durumu EventBus.owner_state_changed'den alır,
## yürüyüş ve koşu gövdenin yer değişiminden çıkar.

const LANTERN := preload("res://assets/props/lantern.glb")
## Uyanıp ayağa kalkması ve yeniden yatması (sn). Bu sürede gövde yerinde durmalı.
const WAKE_TIME := 2.2
const LIE_DOWN_TIME := 2.0
const PEEK_TIME := 2.0
const GET_UP_TIME := 1.0     # sersemlemenin son bu kadarında ayağa kalkar
const LOOK_TIME := 2.5
const DAZE_CLIPS: Array[StringName] = [&"dazed", &"knocked", &"get_up"]
const LANTERN_HANG := 0.34   # m, fenerin tabanı elin bu kadar altında
## Kasanın anahtarı, kalça kemiğinin eksenlerinde: sol arkasında sarkar, arkasından gelen görür.
const BELT := Transform3D(Vector3(0.7, 0.0, -0.7), Vector3.UP, Vector3(0.7, 0.0, 0.7), Vector3(0.25, 0.08, -0.25))
## Yatarken: yatağın sol yanında, yorganın üstünde yatar. Yatağın eksenlerinde, döşeğin yüzünden.
const BELT_IN_BED := Transform3D(Vector3.UP, Vector3(0.25, 0.0, -0.97), Vector3(-0.97, 0.0, -0.25), Vector3(0.66, 0.07, 0.05))
## Kaç kez uyandırıldıysa sol gözü uyurken o kadar aralık kalır.
const LIGHT_SLEEP_PEEK: Array[float] = [0.0, 0.4, 0.55]

## Yatak düğümü (başucu -Z). Uyurken onun üstünde yatar, uyanınca gövdesinin yanına iner.
## Boşsa şatonun sahip yatağıdır; şato da yoksa gövdesinin yerinde yatar.
@export var bed: Node3D
## Yatağın, üstüne yatılan yüzünün yüksekliği (m).
@export var bed_top := 0.42
## Kıyafetin hangi şatonunki olduğu. Boşsa günün şatosu; eklenmeden önce yazılır.
@export var castle: StringName

var state := EventBus.OwnerState.SLEEPING
## Belindeki anahtarın halkası, dünyada; anahtar buradan -Y yönüne uzanır. Yatarken yanında yatar, yürürken sallanır.
var belt := Transform3D.IDENTITY

var _in_bed := 1.0          # 1 yatakta, 0 gövdenin yerinde
var _lantern: Node3D
var _look_left := 0.0
var _lie_left := 0.0
var _dazed_left := 0.0      # yerde oturup sersemlemesinin kalanı
var _wakings := 0           # bu gece kaç kez uyandırıldı

func _ready() -> void:
	super()
	foot_spread = 0.12
	bulk = 0.35
	walk_speed = 2.4
	_set_model(CastleLook.owner(castle if castle else CastleLook.castle_id(self)))
	face = FaceParts.attach(_skeleton, Vector3(0.075, 0.24, 0.177), Vector3(0.062, 0.072, 0.052),
			Color("c98a63"), Vector3(0.0, 0.062, 0.176), Vector3(0.06, 0.05, 0.012))
	_make_lantern()
	EventBus.owner_state_changed.connect(set_state)
	EventBus.owner_sleep_changed.connect(func(wakings: int) -> void: _wakings = wakings)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _wakings = 0)
	# Soygun ortasında katılan oyuncu sinyali kaçırmış olabilir.
	var now: Variant = _body.get(&"state")
	state = now if now is int else EventBus.OwnerState.SLEEPING
	_in_bed = 0.0
	match state:
		EventBus.OwnerState.SLEEPING:
			_in_bed = 1.0
			clips.hold(&"sleep", 1.0, true)
		EventBus.OwnerState.SEARCHING:
			clips.hold(&"search")
		EventBus.OwnerState.CHASING:
			clips.hold(&"chase")
		EventBus.OwnerState.RETURNING:
			clips.hold(&"tired")

func set_state(value: EventBus.OwnerState) -> void:
	if value == state:
		return
	var before := state
	state = value
	for clip_name: StringName in [&"sleep", &"search", &"chase", &"tired"]:
		clips.release(clip_name)
	_lie_left = 0.0
	match state:
		EventBus.OwnerState.SLEEPING:
			_come_round()
			clips.play(&"lie_down")
			# Uyku, yatış hareketi sönmeye başlamadan tam oturur; yoksa sahip yatınca bir an doğrulur.
			_lie_left = LIE_DOWN_TIME - 0.5
		EventBus.OwnerState.SEARCHING:
			clips.hold(&"search")
			# Uyanma, aramanın üstünde oynar.
			if before == EventBus.OwnerState.SLEEPING:
				clips.play(&"wake")
		EventBus.OwnerState.CHASING:
			clips.hold(&"chase")
			if _dazed_left <= 0.0:
				clips.play(&"spot")
		EventBus.OwnerState.RETURNING:
			clips.hold(&"tired")
			# Gezintiye kendiliğinden kalktı.
			if before == EventBus.OwnerState.SLEEPING:
				clips.play(&"wake")
	for clip_name: StringName in DAZE_CLIPS:
		clips.lift(clip_name)  # yerdeyken durumu değişse de oturmaya devam eder

# --- Yapay zekânın çağırdıkları ---

func look_at_point(point: Vector3) -> void:
	super(point)
	_look_left = LOOK_TIME

## Saklanma yerine bakar. kind: chest, bed, wardrobe, curtain.
func peek(kind: StringName) -> void:
	clips.play(&"peek_low" if kind == &"chest" or kind == &"bed" else &"peek_high")

func catch_player(player: Node3D) -> void:
	look_at_point(player.global_position + Vector3.UP)
	clips.play(&"catch")

## Kafasına eşya geldi. Uyurken ve kalkarken uyanma hareketi zaten oynar.
func struck() -> void:
	if state != EventBus.OwnerState.SLEEPING and clips.time_of(&"wake") > WAKE_TIME:
		clips.play(&"struck")

## Yere düşüp oturur, başı döner; seconds dolduğunda ayaktadır. Bu sürede gövde yerinde durmalı.
func dazed(seconds: float) -> void:
	_dazed_left = seconds
	clips.release(&"struck")
	clips.release(&"get_up")
	clips.hold(&"dazed")
	clips.play(&"knocked")

func is_dazed() -> bool:
	return _dazed_left > 0.0

func _come_round() -> void:
	_dazed_left = 0.0
	for clip_name: StringName in DAZE_CLIPS:
		clips.release(clip_name)

## Açtığı dolabın kapağı yüzüne çarptı.
func slammed() -> void:
	clips.play(&"slammed")

# --- Kare kare ---

func _shape_pose(delta: float) -> void:
	_look_left -= delta
	if _look_left <= 0.0:
		look_ahead()
	if _lie_left > 0.0:
		_lie_left -= delta
		if _lie_left <= 0.0:
			clips.hold(&"sleep")
	if _dazed_left > 0.0:
		var before := _dazed_left
		_dazed_left -= delta
		if _dazed_left <= GET_UP_TIME and before > GET_UP_TIME:
			clips.release(&"dazed")
			clips.play(&"get_up")
	var asleep := state == EventBus.OwnerState.SLEEPING and _lie_left <= 0.0
	var peek_now := LIGHT_SLEEP_PEEK[mini(_wakings, LIGHT_SLEEP_PEEK.size() - 1)] if asleep else 0.0
	face.peek = move_toward(face.peek, peek_now, delta)
	var waking := clips.time_of(&"wake") < 0.95
	var lying := state == EventBus.OwnerState.SLEEPING and _lie_left < 0.7
	_in_bed = move_toward(_in_bed, 1.0 if waking or lying else 0.0, delta / 0.6)

func _place_root(root: Transform3D) -> Transform3D:
	if _in_bed <= 0.0:
		return root
	# Yeni günde şato değişir; eskisinin yatağı ağaçtan çıkmış ya da silinmiş olabilir.
	if not is_instance_valid(bed) or not bed.is_inside_tree():
		bed = _castle_bed()
	if not bed:
		return root
	var on_bed := bed.global_transform.orthonormalized().translated_local(Vector3(0.0, bed_top, 0.22))
	var k := smoothstep(0.0, 1.0, _in_bed)
	var between := root.interpolate_with(on_bed, k)
	between.origin.y += sin(PI * k) * 0.15
	return between

func _castle_bed() -> Node3D:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.OWNER_BED]):
		if is_instance_valid(marker.model) and marker.model.is_inside_tree():
			return marker.model
	return null

# --- Fener ---

func _make_lantern() -> void:
	_lantern = LANTERN.instantiate()
	add_child(_lantern)
	var light := OmniLight3D.new()
	light.light_color = Color("ffbf73")
	light.omni_range = 6.0
	light.light_energy = 1.6
	light.position.y = 0.15
	_lantern.add_child(light)

## Fener elden sarkar; el nasıl dönerse dönsün dik durur, yürürken sallanır.
func _after_solve() -> void:
	_hang_key()
	var up := state != EventBus.OwnerState.SLEEPING and not (clips.time_of(&"wake") < 1.5)
	_lantern.visible = up
	if not up:
		return
	var hand := rig.bone_transform(HumanRig.R_HAND)
	var grip := hand * Vector3(-0.10, -0.03, 0.0)
	grip.y = maxf(grip.y, LANTERN_HANG)  # yere oturunca fener de yere konur
	var swing := Vector3(_sway.value.z * 2.0 + sin(_clock * 5.0) * 0.12 * _moving, 0.0, -_sway.value.x * 2.0)
	_lantern.transform = Transform3D(Basis.from_euler(swing), grip) * Transform3D(Basis.IDENTITY, Vector3.DOWN * LANTERN_HANG)

func _hang_key() -> void:
	var swing := Vector3(sin(_clock * 5.0) * 0.14 * _moving - _sway.value.x * 1.5, 0.0, _sway.value.z * 1.5)
	belt = global_transform * Transform3D(Basis.from_euler(swing), rig.bone_transform(HumanRig.HIPS).origin) * BELT
	if _in_bed > 0.0 and is_instance_valid(bed) and bed.is_inside_tree():
		var beside := bed.global_transform.orthonormalized() * BELT_IN_BED.translated(Vector3.UP * bed_top)
		belt = belt.interpolate_with(beside, smoothstep(0.0, 1.0, _in_bed))
