class_name ThiefView
extends HumanView
## Hırsızın görüntüsü. PlayerBody'nin altına konur (thief_view.tscn), gerisini kendisi izler:
## yer değişimi, boy, çömelme, zıplama gövdeden; aktarım, konuşma, yakalanma, saklanma EventBus'tan gelir.
## Yerel oyuncunun kamerası gövdenin altındaysa kendiliğinden birinci şahıs görünüme geçer.

const MODEL := preload("res://assets/characters/thief.glb")
const COLORS: Array[Color] = [
	Color("d8433f"), Color("3f7fc4"), Color("4c9a58"), Color("f2b632"), Color("8a55b5"),
]
const HATS: Array[String] = ["hat_beanie", "hat_bowler", "hat_top", "hat_bandana", "hat_propeller"]
const FIDGET_AFTER := 6.0
const HAT_POP := 0.35            # sn, yeni şapkanın başa oturması
const TALK_LOOK_RANGE := 7.0
const WIND_FEEL := 2.5         # itişin, gövdenin yatmasına katkısı
const CAUGHT_TIME := 1.2       # sn, yakalanınca havada çırpınma
const STOOP_MAX := 0.68        # en kısa arkadaşına boy verirken ya da alırken ne kadar çömeldiği
const STOOP_SPEED := 0.8       # /sn
const STOOP_BOW := Vector3(34.0, 20.0, 14.0)  # derece, tam eğilince kalçanın, belin ve göğsün öne yatması
const LEAN_IN := Vector3(9.0, 7.0, 5.0)     # derece, eli yetişmeyenin arkadaşına uzanırken kalçasına, beline ve göğsüne eklenen
const LEAN_HIPS := 0.13        # bacak boyu cinsinden; uzananın kalçası bu kadar öne gider, böylece başı alçalmaz
const STOOP_BACK := -0.02      # bacak boyu cinsinden; eğilen, çömelen gibi kalçasını geriye almaz, arkadaşına uzanır
const PALM := 0.12             # m, normal boyda bilekten avuca
const ARM_NORMAL := 0.60       # m, etkileşimin görünen_yer uzaklığına (0,62 m) yetişen kol
const REACH_TIME := 0.55       # sn, uzanıp geri çekme; ortasında el en uzaktadır
const SLIDE_TIME := 0.32       # sn, saklanma yerine atlaması ve çıkması
const SLIDE_FAR := 3.5         # m, bundan uzağa (zindana) atlanmaz
const GRIP_TIME := 0.15        # sn, elin eşyanın yerine gelmesi ve bırakınca inmesi
const IN_PLACE := Vector2(0.015, 0.06)  # m, normal boyda: el, eşyanın ekrandaki yerine bu kadar yakınken eşya oradadır
const OPEN_PALM := 0.8         # kısa kollunun iterken ya da savrulurken açık eli göze en az bu kadar uzaktır; yoksa ekranı kaplar
const LAUGH_AFTER := 0.45      # sn, şakayı yapan arkadaşının hâlini görüp güler
const JOLT := Vector2(26.0, 14.0)  # derece, itilen ya da vurulan gövdenin yatması: bel ve göğüs toplamı, kalça
const NOSE := Vector3(0.0, 0.165, 0.245)      # burnun ucu ve alın, Head kemiğine göre (başın katı 1 iken)
const BROW := Vector3(-0.02, 0.365, 0.215)
const THUMB_TIP := Vector3(0.128, 0.0, 0.120)  # başparmağın ucu ve avucun ortası, sol bileğe göre (girth 1 iken)
const PALM_AT := Vector3(0.085, 0.0, 0.0)
const WIDE: Dictionary[StringName, float] = {&"twerk": 0.14, &"chicken": 0.05}  # emote'ta ayakların açılması, bacak boyu
## Kâğıt tutan sol elin ve masada duran elin yönü; sağ elde aynalanır.
static var CARD_PALM := HumanPose.facing(Vector3(-0.75, 0.55, 0.1), Vector3(-0.1, 0.35, -1.0))
static var TABLE_PALM := HumanPose.facing(Vector3(-0.35, -0.05, 0.95), Vector3.DOWN)
const CARD_GRIP: Array[Vector3] = [Vector3(0.10, 0.10, 0.12), Vector3(0.14, 0.3, 0), Vector3(62, 10, 10)]
const CARD_AT := Vector3(0.10, -0.035, 0.03)  # yelpazenin alt ucu, sol bileğe göre (girth 1 iken)
const BOOK := preload("res://assets/props/book_single.glb")
const BOOK_SIZE := 0.156     # m, kapağından kapağına
const ARM_SLIDE := 0.10     # m, girth katı; kolun kökü gövdenin önünde en çok bu kadar kayar, daha çoğu kopuk görünür
const NEARER := 0.3         # emote'ta kendi gövdesinin çizim derinliğinin kısalması; yarım metredeki el 14 cm'de sayılır
const OUTSIDE := 0.45       # m, girth katı; kamera gövdenin ekseninden bu kadar uzaksa oyuncu kendini dışarıdan görür
## Kendi gözünden bakan için gövdenin yeri, girth katı: boyun gözün bu kadar gerisinde ve en az bu kadar altındadır.
const NECK_BACK := 0.14
const NECK_DROP := 0.24
const NECK_LEAN := 0.17     # kısanın gövdesi, elleri kadraja yetişsin diye en çok bu kadar öne gelir
const LOW_HANDS := 0.45     # yakındaki elin parmak uçları, gözün her 1 m ilerisi için bu kadar yanda ve aşağıda kalır
const HAND_SIZE := Vector2(0.06, 0.12)  # elin bilekten yana ve yukarı taşan yeri, girth katı
## Görüntü katmanları: kendi gözünden bakanın bütün gövdesini yalnız aynalar, başsız gövdesini yalnız kendi gözü görür.
## İlki kameraların kendiliğinden gördüğü 20 katmanın dışındadır.
const REFLECTED := 1 << 20
const OWN_EYES := 1 << 12

## Kazağın rengi.
@export var color := COLORS[0]: set = set_color
## assets/characters içindeki şapkanın adı; boşsa şapka yok.
@export var hat := "": set = set_hat

## Rüzgâr (dünya, m/sn). Gövde ona karşı yatar. Şatodaki rüzgâr (PlayerBody.outside_push) buna eklenir.
var wind := Vector3.ZERO
## İçinde saklandığı yerin türü: chest, bed, wardrobe, curtain; dışarıdayken boş. hide_in() yazar.
var hide_kind: StringName = &""
## Kendi gözünden, karşısındaki aynada yüzünü görüyor; aynalar yazar (`MirrorEye`).
var before_mirror := false

var _player: PlayerBody
var _shown_height := Tuning.HEIGHT_BASE
var _stretch := Spring.new(2.6, 0.32)
var _measured := 0.0
var _givers: Dictionary[int, bool] = {}  # şu an bana boy verenler
var _partner: Node3D          # boy alıp verdiği arkadaş
var _stoop := 0.0              # kısa arkadaşına eğilme, çömelmeyle aynı ölçüde
var _lean_in := 0.0            # uzak duran arkadaşına uzanma, 0-1
var _reach_to := Vector3.ZERO
var _reach_left := 0.0
var _carry_box := Vector3.ZERO  # taşınan eşyanın ölçüsü, sıfırsa taşımıyor
var _held_frames := 0          # hold_item bu kadar kare daha çağrılmazsa el boşalmıştır
var _held_small := false
var _holding := HandGrip.new()  # küçük eşyanın tutuluşu
var _grip := 0.0               # sağ el küçük eşyayı ne kadar tutuyor
var _taking := false           # eşya henüz raftan ele geliyor
var _taken_from := Transform3D.IDENTITY
var _taken_size := Vector3.ZERO  # raftan gelen eşyanın ölçüsü; değişirse başka cebe geçilmiştir
var _held_seen := Transform3D.IDENTITY  # kendi gözünden: eşyanın _seen_from'a göre yeri
var _still := 0.0
var _spot := -1                # içinde saklandığı yer
var _spot_yaw := 0.0           # o yerden dışarı bakış yönü
var _shut_spot := -1           # kapağını tuttuğu yer
var _shut_grip := Vector3.ZERO
var _shut_leaves: Array[Node3D] = []  # o yerin kapakları; sarsılınca eller de onlarla gider
var _shut := 0.0               # ellerin kapağa varması, 0-1
var _straight := 0.0           # saklanırken doğrulma oranı, 0-1
var _slide_left := 0.0
var _slide_from := Transform3D.IDENTITY
var _dangle_left := 0.0
var _stun_left := 0.0
var _laugh_in := 0.0           # 0'dan büyükse gülmesine kalan süre
var _own_shift := Vector3.ZERO  # kendi gözünden, ellerini görsün diye gövdenin kayması
var _low_hands := 0.0           # kendi gözünden: tutan ellerin görüşün altına inmesi, 0-1
var _outward := 0.0             # emote'taki eller kameranın önünde değil, dışarıdan göründüğü yerde, 0-1
var _shove_pitch := 0.0        # iterken kolların aşağı (eksi) ya da yukarı bakması, radyan
var _jolt := Spring.new(1.9, 0.38)  # itilince gövdenin savrulması; yatay, modelin yönünde
var _swimming := false
var _look_body: Node3D         # konuşan arkadaş
var _look_left := 0.0
var _seat := Transform3D.IDENTITY  # oturduğu yer, dünyada
var _seated := false
var _sit := 0.0                # oturma duruşunun oranı, 0-1
var _stands := false           # masayı görmek için sandalyede ayakta duruyor
var _on_feet := 0.0            # onun oranı, 0-1
var _table_reach := PackedFloat32Array([0.0, 0.0])  # elin masaya yetişmesi, 0-1
var _cards: CardFan
var _book: Node3D              # en küçüklerin ayağının altındaki
var _emote: StringName = &""   # süren ya da sönmekte olan emote klibi
var _talking := false
var _humming := false
var _owner_awake := false
var _first_person := false
var _headless: MeshInstance3D
var _mesh: MeshInstance3D
var _hat_node: Node3D

## Büyük eşya bunun altına konur; kucakta tutulan yeri izler.
var carry_anchor := Node3D.new()

static var _headless_mesh: ArrayMesh
static var _drawn_depth := 1.0  # onun gereçlerindeki çizim derinliği; 1 olduğu yerde

func _ready() -> void:
	super()
	_player = _body as PlayerBody
	_set_model(MODEL)
	_mesh = _skeleton.get_node("Body")
	face = FaceParts.attach(_skeleton, Vector3(0.075, 0.25, 0.162), Vector3(0.062, 0.072, 0.052),
			Color("c98a63"), Vector3(0.01, 0.072, 0.166), Vector3(0.055, 0.045, 0.012))
	carry_anchor.name = "CarryAnchor"
	add_child(carry_anchor)
	if _player:
		_player.get_node("Placeholder").visible = false
		_shown_height = _player.height
	_stretch.reset(Vector3.UP * _shown_height)
	_apply_height(_shown_height)
	set_color(color)
	set_hat(hat)
	_listen()
	_dress_from_lobby()

# --- Kılık ---

## Lobi sırasına göre renk (0-4); hat_index HATS'taki sırası, verilmezse o sıranın kendi şapkası.
func dress(slot: int, hat_index := slot) -> void:
	color = COLORS[slot % COLORS.size()]
	hat = HATS[posmod(hat_index, HATS.size())]

func _dress_from_lobby() -> void:
	if _player and _player.peer_id in Net.players:
		var member := Net.players[_player.peer_id]
		dress(member.slot, member.hat)

func set_color(value: Color) -> void:
	color = value
	if _mesh == null:
		return
	for i in _mesh.mesh.get_surface_count():
		var material := _mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if material.resource_name == "player_color":
			material = material.duplicate()
			material.albedo_color = color
			_mesh.set_surface_override_material(i, material)
			if _headless:
				material.use_z_clip_scale = true
				_headless.set_surface_override_material(i, material)

## Askıdan seçilen şapka başına zıplayarak oturur.
func set_hat(value: String) -> void:
	if value == hat and _hat_node:
		return
	hat = value
	var changed := _hat_node != null
	if _hat_node:
		_hat_node.free()
		_hat_node = null
	if hat != "" and _skeleton:
		_hat_node = (load("res://assets/characters/%s.glb" % hat) as PackedScene).instantiate()
		bone_socket(&"Head").add_child(_hat_node)
		_hat_node.position.y = BodyStretch.HEAD
		_fit_hat()
		_refresh_first_person()
		if changed:
			_hat_node.create_tween().tween_property(_hat_node, ^"scale", Vector3.ONE, HAT_POP).from(Vector3.ONE * 0.4) \
					.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Yatağın altına şapka sığmaz, yorganı delerdi.
func _fit_hat() -> void:
	if _hat_node:
		_hat_node.visible = hide_kind != &"bed"

# --- Kâğıt masası ---

## Sandalyeye oturur. seat: oturma yerinin ortası, yerden SeatPose.SEAT yukarıda; +Z masaya bakar.
## Görüntüsü gövdesinin nerede olduğuna bakmaz, hep seat'tedir.
func sit_on(seat: Transform3D) -> void:
	_slide()
	_seat = seat.orthonormalized()
	_seated = true
	_stands = _shown_height < SeatPose.STANDS.x
	_on_feet = 1.0 if _stands else 0.0
	clips.release(_emote)

func stand_up() -> void:
	if _seated:
		_slide()
	_seated = false
	hold_cards(0)

## Oturanın gözü, dünyada. Gövde bunun eye_height() kadar altına konunca kamera tam buraya gelir.
func seated_eye() -> Vector3:
	return _seat_root() * SeatPose.eye(rig, girth, _head_height(), _on_feet)

## Sol elinde yelpaze gibi tuttuğu kâğıtlar. Kendi gözünde görünmez; oyuncunun kendi elini ekran çizer.
func hold_cards(count: int) -> void:
	if _cards == null:
		if count <= 0:
			return
		_cards = CardFan.new()
		_cards.name = "Cards"
		add_child(_cards)
	_cards.count = count

func _seat_root() -> Transform3D:
	var yaw := atan2(_seat.basis.z.x, _seat.basis.z.z)
	return Transform3D(Basis(Vector3.UP, yaw), _seat.origin + Vector3.UP * (_lift() - SeatPose.SEAT))

func _lift() -> float:
	return SeatPose.lift(_shown_height, _on_feet)

func _update_seat(delta: float) -> void:
	_sit = move_toward(_sit, 1.0 if _seated else 0.0, delta / SLIDE_TIME)
	if _seated:
		crouch = 0.0
		_stands = _shown_height < (SeatPose.STANDS.y if _stands else SeatPose.STANDS.x)
		_on_feet = move_toward(_on_feet, 1.0 if _stands else 0.0, delta / SLIDE_TIME)
	_show_book(SeatPose.book(_shown_height) if _seated else 0.0)

func _show_book(thick: float) -> void:
	if _book == null:
		if thick <= 0.0:
			return
		_book = BOOK.instantiate()
		add_child(_book)
	_book.visible = thick > 0.02
	# Kitap yan yatar: kendi x'i yukarı bakar.
	_book.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5).scaled_local(Vector3(maxf(thick, 0.02) / BOOK_SIZE, 1.0, 1.0)),
			Vector3(0.0, -thick * 0.5, SeatPose.STAND_AHEAD))

## Oturunca elleri masada, kâğıt tutuyorsa sol eli göğsünün önünde durur.
func _sit_pose() -> void:
	var weight := smoothstep(0.0, 1.0, _sit)
	SeatPose.write(pose, rig, girth, _on_feet, weight, _clock + _seed)
	var cards := _holding_cards()
	for side in 2:
		var holds := cards and side == 0
		HumanPose.put_fingers(pose, side, CARD_GRIP if holds else HumanPose.LOOSE, weight)
		pose[HumanPose.L_LITTLE + side].z = weight * (1.0 if holds else _table_reach[side])
		pose[HumanPose.L_PALM + side] = CARD_PALM if holds else TABLE_PALM
	if cards:
		pose[HumanPose.HEAD].x += 7.0 * weight
	if not cards or _table_reach[1] > 0.5:
		# Arada bir masaya parmaklarıyla vurur.
		var bored := smoothstep(0.75, 0.95, sin((_clock + _seed) * 0.55)) * weight
		var tap := _clock * 15.0
		pose[HumanPose.R_FINGERS] += Vector3(sin(tap), sin(tap + 1.1), sin(tap + 2.2)) * 0.22 * bored
		pose[HumanPose.R_LITTLE].x += sin(tap + 3.3) * 0.22 * bored

func _holding_cards() -> bool:
	return _cards != null and _cards.count > 0 and not _first_person

func _rest_hands() -> void:
	var weight := smoothstep(0.0, 1.0, _sit) * (1.0 - clips.weight_of(_emote))
	for side in 2:
		var at := SeatPose.table_hand(side, girth, _lift())
		_table_reach[side] = smoothstep(1.12, 0.95, _shoulder_now(side).distance_to(at) / rig.arm_length)
		if side == 0 and _holding_cards():
			at = SeatPose.card_hand(rig, girth, _lift())
			_send_hand(side, global_transform * at, weight)
		else:
			_send_hand(side, global_transform * at, weight * _table_reach[side])

## Kâğıtların arkası parmaklara dayanır, yüzü tutana bakar.
func _after_solve() -> void:
	_keep_hand_in_front()
	if _cards == null:
		return
	_cards.visible = _seated and _holding_cards()
	if not _cards.visible:
		return
	var up := Vector3(0.45, 0.0, 0.89)
	var front := Vector3.DOWN
	var local := Basis(up.cross(front), up, front).scaled_local(Vector3.ONE * clampf(girth, 0.75, 1.35))
	var hand := Basis(rig.turn[HumanRig.L_HAND])
	_cards.transform = Transform3D(hand * local, rig.at[HumanRig.L_HAND] + hand * CARD_AT * girth)

# --- Eşya masasının çağırdıkları ---

## Sağ eliyle dünyadaki bir noktaya uzanır: eşya alma, kapı, kol.
func reach_to(point: Vector3) -> void:
	_reach_to = point
	_reach_left = REACH_TIME
	clips.play(&"reach")

## Eşya eldeyken her karede, görüntü yerini aldıktan sonra çağrılır; eşyanın duracağı yeri (tabanının ortası) verir.
## Çağrı kesilince kollar iner. Kendi gözünden bakanın eli eşyayı seen_at'ta tutar; el oradan ayrılırsa (rafa ya da
## kapıya uzanırsa, cebinden çıkarırken) küçük eşya elle birlikte gider.
## grip: küçük eşyanın elde görünen büyüklüğüyle tutuluşu.
func hold_item(item_size: Vector3, large: bool, seen_at: Transform3D, grip: HandGrip = null) -> Transform3D:
	_held_frames = 2
	if large:
		start_carry(item_size)
	else:
		stop_carry()
		clips.hold(&"hold")
		_holding = grip if grip else HandGrip.new()
	_held_small = not large
	if _taken_size == Vector3.ZERO:
		_taken_size = item_size
	if _first_person and large:
		var at := _hugged(item_size, seen_at)
		_held_seen = _seen_from(true).affine_inverse() * at
		return at
	var held := Transform3D(global_transform.basis.orthonormalized(), carry_anchor.global_position - Vector3.UP * item_size.y * 0.5)
	if not large:
		held = _gripping() * _holding.at.affine_inverse()
	if _first_person:
		_held_seen = _seen_from(false).affine_inverse() * seen_at
		var gap := gripping_at().distance_to(_holding.held_at(seen_at).origin) / girth
		held = _gripping() * Transform3D(Basis(Vector3.UP, _holding.turned)) * _holding.at.affine_inverse()
		held = seen_at.interpolate_with(held, smoothstep(IN_PLACE.x, IN_PLACE.y, gap))
	var way := taken(item_size)
	if way < 1.0:
		return _taken_from.interpolate_with(held, way)
	_taking = false
	return held

## Kendi gözünden kucağa alınan eşya elin gelmesini beklemez, iki kol onu olduğu yerden getirir. Yolda dönerken
## köşesi yüze girmesin diye ortası değil, oyuncuya bakan yüzü düz gider.
func _hugged(item_size: Vector3, seen_at: Transform3D) -> Transform3D:
	if taken(item_size) >= 1.0:
		if _taking:
			_reach_left = 0.0
		_taking = false
		return seen_at
	var way := smoothstep(0.0, 0.7, 1.0 - _reach_left / REACH_TIME)
	var at := _taken_from.interpolate_with(seen_at, way)
	var ahead := global_transform.basis.z.normalized()
	var deep := func(box: Transform3D) -> float: return (ahead * box.basis).abs().dot(item_size) * 0.5
	at.origin += ahead * (deep.call(at) - lerpf(deep.call(_taken_from), deep.call(seen_at), way))
	return at

## Eşya alındı: el grab noktasına uzanır. Eşya, el varana kadar at'ta durur, sonra elle birlikte gelir.
func take_from(at: Transform3D, grab: Vector3) -> void:
	reach_to(grab)
	_taking = true
	_taken_from = at.orthonormalized()
	_taken_size = Vector3.ZERO

## Bu ölçüdeki eşya raftan ele gelen yolun ne kadarını geçti (0-1). El ona varana kadar 0; uzanılmıyorsa ya da
## bu arada başka bir cebe geçildiyse 1.
func taken(item_size: Vector3) -> float:
	if not _taking or _reach_left <= 0.0 or _taken_size not in [Vector3.ZERO, item_size]:
		return 1.0
	return smoothstep(0.35, 0.75, 1.0 - _reach_left / REACH_TIME)

## Kendi gözünden: eldeki eşyanın kameraya uzaklığı ve boyu bununla çarpılır. Ekranda aynı büyüklükte görünür
## ama cücenin kısa kolu ona yetişir, devin kalın eldiveni de onu örtmez.
func view_scale() -> float:
	return minf(rig.arm_length / ARM_NORMAL, girth)

## Eşya elden çıktı. how: put (önüne koydu), throw (fırlattı); elinden düştüyse çağrılmaz.
func let_go(how: StringName) -> void:
	_empty_hands()
	clips.play(how)

func _empty_hands() -> void:
	_held_frames = 0
	_held_small = false
	_taking = false
	clips.release(&"hold")
	stop_carry()

## Sağ elin küçük eşyayı tuttuğu yer, dünyada.
func gripping_at() -> Vector3:
	return _gripping().origin

func _gripping() -> Transform3D:
	var hand := Transform3D(Basis(rig.turn[HumanRig.R_HAND]), rig.at[HumanRig.R_HAND])
	return global_transform.orthonormalized() * hand * _holding.in_hand(girth)

## Büyük eşyayı kucaklar. box: eşyanın ölçüsü (m); carry_anchor eşyanın ortasının yeridir.
func start_carry(box: Vector3) -> void:
	_carry_box = box
	clips.release(_emote)
	clips.hold(&"carry")

func stop_carry() -> void:
	if _carry_box == Vector3.ZERO:
		return
	_carry_box = Vector3.ZERO
	clips.release(&"carry")

# --- Olaylar ---

func _listen() -> void:
	EventBus.height_flow_started.connect(_on_flow_started)
	EventBus.height_flow_stopped.connect(_on_flow_stopped)
	EventBus.talking_changed.connect(_on_talking_changed)
	EventBus.owner_state_changed.connect(_on_owner_state_changed)
	EventBus.player_caught.connect(_on_player_caught)
	EventBus.player_freed.connect(_on_player_freed)
	EventBus.player_grabbed.connect(_on_player_grabbed)
	EventBus.player_released.connect(_on_player_released)
	EventBus.player_stunned.connect(_on_player_stunned)
	EventBus.player_shoved.connect(_on_player_shoved)
	EventBus.humming_changed.connect(_on_humming_changed)
	EventBus.player_emoted.connect(_on_player_emoted)
	EventBus.lobby_changed.connect(_dress_from_lobby)
	EventBus.hide_entered.connect(_on_hide_entered)
	EventBus.hide_exited.connect(_on_hide_exited)
	EventBus.hide_state_changed.connect(_on_hide_state_changed)
	EventBus.hide_held.connect(_on_hide_held)
	EventBus.phase_changed.connect(_on_phase_changed)

func _is_me(id: int) -> bool:
	return _player != null and id == _player.peer_id

func _find_player(id: int) -> Node3D:
	for other in get_tree().get_nodes_in_group(&"players"):
		if other.peer_id == id:
			return other
	return null

func _on_flow_started(giver: int, receiver: int) -> void:
	if _is_me(giver):
		_partner = _find_player(receiver)
		clips.hold(&"give")
	elif _is_me(receiver):
		_partner = _find_player(giver)
		_givers[giver] = true
		clips.hold(&"receive")

func _on_flow_stopped(giver: int, receiver: int, _reason: EventBus.HeightStop) -> void:
	if _is_me(giver):
		clips.release(&"give")
		_stretch.kick(Vector3.DOWN * 0.4)
	elif _is_me(receiver):
		_givers.erase(giver)
		if not _givers.is_empty():
			_partner = _find_player(_givers.keys()[0])
			return
		clips.release(&"receive")
		_stretch.kick(Vector3.UP * 0.5)
	else:
		return
	_partner = null

func _on_talking_changed(id: int, talking: bool) -> void:
	if _is_me(id):
		_talking = talking
	elif talking and _partner == null:
		var speaker := _find_player(id)
		if speaker and speaker.global_position.distance_to(_body.global_position) < TALK_LOOK_RANGE:
			_look_body = speaker
			_look_left = 3.0

func _on_owner_state_changed(state: EventBus.OwnerState) -> void:
	var awake := state == EventBus.OwnerState.SEARCHING or state == EventBus.OwnerState.CHASING
	if awake and not _owner_awake:
		clips.play(&"startle")
	_owner_awake = awake

func _on_player_caught(id: int) -> void:
	if _is_me(id):
		clips.release(_emote)
		clips.hold(&"caught")
		_dangle_left = CAUGHT_TIME

func _on_player_freed(id: int) -> void:
	if _is_me(id):
		_dangle_left = 0.0
		clips.release(&"caught")
		clips.release(&"jailed")
		clips.play(&"cheer")

func _on_player_grabbed(id: int, _obstacle: int) -> void:
	if _is_me(id):
		clips.release(_emote)
		clips.hold(&"grabbed")

func _on_player_released(id: int) -> void:
	if _is_me(id):
		clips.release(&"grabbed")

## Arkadaşının attığı eşya başına geldi ya da dev itti. Üst üste gelirse süre uzar.
func _on_player_stunned(id: int, by: int, seconds: float) -> void:
	if _is_me(id):
		_stun_left = maxf(_stun_left, seconds)
		clips.hold(&"stunned")
		clips.release(&"laugh")
		clips.release(&"come_round")
		clips.release(_emote)
		clips.lift(&"shoved")  # devin ittiği önce savrulur, sonra başı döner
		_laugh_in = 0.0
		var thrower := _find_player(by)
		if thrower and thrower != _body:
			_kick_body(_body.global_position - thrower.global_position, 0.8)
	elif _is_me(by):
		_laugh_at(id)

func _on_player_shoved(id: int, by: int, velocity: Vector3) -> void:
	if _is_me(id):
		clips.play(&"shoved")
		_kick_body(velocity, clampf(velocity.length() / 4.0, 0.7, 1.3))
	elif _is_me(by):
		var friend := _find_player(id)
		if friend:
			var way := friend.global_position - _body.global_position
			var chest := (_height_of(friend) - _shown_height) * 0.7
			_shove_pitch = clampf(atan2(way.y + chest, maxf(Vector2(way.x, way.z).length(), 0.3)), -1.1, 0.9)
		clips.play(&"shove")
		_laugh_at(id)

func _height_of(friend: Node3D) -> float:
	return (friend as PlayerBody).height if friend is PlayerBody else Tuning.HEIGHT_BASE

func _laugh_at(id: int) -> void:
	if _stun_left > 0.0:
		return
	_laugh_in = LAUGH_AFTER
	_look_body = _find_player(id)
	_look_left = LAUGH_AFTER + 1.8

## way: dünyada itişin yönü. Üst gövde o yana savrulup yaylanır.
func _kick_body(way: Vector3, strength: float) -> void:
	var local := motion.root.basis.inverse() * Vector3(way.x, 0.0, way.z)
	_jolt.kick(local.normalized() * strength * 17.0)

func _on_humming_changed(id: int, humming: bool) -> void:
	if _is_me(id):
		_humming = humming

## Boş emote bitirir. Sağ eli dolu olan sol eliyle yapar.
func _on_player_emoted(id: int, emote: StringName) -> void:
	if not _is_me(id):
		return
	clips.release(_emote)
	if emote not in Emotes.ALL or (_seated and emote in Emotes.WHOLE_BODY):
		return
	_emote = StringName(emote + EmoteClips.LEFT) if _held_small else emote
	if emote in Emotes.SECONDS:
		clips.play(_emote)
	else:
		clips.hold(_emote)

func _on_hide_entered(spot: int, id: int) -> void:
	if _is_me(id):
		_slide()
		_spot = spot
		clips.release(_emote)
		clips.hold(_hide_clip())

## Yerin duruşuna geçer. Hiding her makinede çağırır; gövdesi haberden sonra kurulan da böyle bulunur.
func hide_in(s: HideSpot) -> void:
	_spot = s.spot_id
	_spot_yaw = s.facing()
	_set_hide_kind(s.tag)
	_on_hide_state_changed(_spot, s.state)

func _on_hide_exited(_from: int, id: int) -> void:
	if _is_me(id):
		_slide()
		_spot = -1
		clips.release(&"hide_peek")
		clips.release(&"hide_push")
		_set_hide_kind(&"")

func _set_hide_kind(kind: StringName) -> void:
	hide_kind = kind
	_fit_hat()
	for other: String in Tuning.HIDE_MAX:
		if other != kind:
			clips.release(&"hide_%s" % other)

func _hide_clip() -> StringName:
	return StringName("hide_%s" % (hide_kind if hide_kind != &"" else &"wardrobe"))

## Kapağı aralayınca bakar, nefesini tutunca donar, nefesi yetmeyince soluk soluğa kalır.
func _on_hide_state_changed(spot: int, state: int) -> void:
	if spot == _shut_spot:
		if state & HideSpot.PUSHING:
			clips.hold(&"hold_shut_hard")
		else:
			clips.release(&"hold_shut_hard")
	if spot != _spot:
		return
	if state & HideSpot.PUSHING and _hide_clip() == &"hide_wardrobe":
		clips.hold(&"hide_push")
	else:
		clips.release(&"hide_push")
	clips.hold(_hide_clip(), 0.0 if state & HideSpot.HOLDING else 2.6 if state & HideSpot.WINDED else 1.0)
	if state & HideSpot.AJAR:
		clips.hold(&"hide_peek")
	else:
		clips.release(&"hide_peek")

## Arkadaşının saklandığı kapağı tutuyor. grip: iki elinin ortası, dünyada.
func _on_hide_held(spot: int, by: int, grip: Vector3) -> void:
	if _is_me(by):
		_shut_spot = spot
		_shut_grip = grip
		_shut_leaves = _leaves_of(spot)
		clips.hold(&"hold_shut")
	elif spot == _shut_spot:
		_let_shut_go()

func _leaves_of(spot: int) -> Array[Node3D]:
	var leaves: Array[Node3D] = []
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE]):
		if marker.id != spot:
			continue
		for part: String in HideSpot.PARTS:
			var leaf := marker.find_child(part, true, false) as Node3D
			if leaf:
				leaves.append(leaf)
	return leaves

func _let_shut_go() -> void:
	_shut_spot = -1
	_shut_leaves.clear()
	clips.release(&"hold_shut")
	clips.release(&"hold_shut_hard")

## Gövde bir anda yer değiştirir; görüntüsü oraya küçük bir sıçrayışla gider.
func _slide() -> void:
	_slide_left = SLIDE_TIME
	_slide_from = global_transform

func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	for clip_name: StringName in [&"caught", &"jailed", &"defeat", &"give", &"receive", &"grabbed", &"stunned"]:
		clips.release(clip_name)
	clips.release(_emote)
	_owner_awake = false
	_dangle_left = 0.0
	_stun_left = 0.0
	_laugh_in = 0.0
	_let_shut_go()
	stand_up()
	_partner = null
	_givers.clear()
	if phase == EventBus.Phase.VICTORY:
		clips.play(&"cheer")
	if phase == EventBus.Phase.GAME_OVER:
		clips.hold(&"defeat")

# --- Kare kare ---

func _standing_height() -> float:
	return _shown_height

func _head_height() -> float:
	return BodyStretch.head_height(_shown_height)

func _eye_at() -> Vector3:
	return super() if not _seated else SeatPose.eye(rig, girth, _head_height(), _on_feet)

func _is_grounded() -> bool:
	return _seated or super()

## Otururken yerinden oynayan gövde adım atmış sayılmaz.
func _on_foot_down(side: int, at: Vector3) -> void:
	if not _seated:
		super(side, at)

func animate(delta: float) -> void:
	if _player:
		_shown_height = move_toward(_shown_height, _player.height, BodyTuning.HEIGHT_SMOOTH * delta)
		crouch = clampf(1.0 - _player.body_height / _shown_height, 0.0, 0.7)
	# Dolaba çömelerek giren de içeride doğrulur; yoksa öne uzanan başı kapaktan dışarı çıkar.
	_straight = move_toward(_straight, 1.0 if _spot >= 0 else 0.0, delta / SLIDE_TIME)
	crouch *= 1.0 - _straight
	_slide_left = maxf(_slide_left - delta, 0.0)
	_stoop = move_toward(_stoop, _wanted_stoop(), STOOP_SPEED * delta)
	crouch = maxf(crouch, _stoop)
	_lean_in = clampf(_lean_in + _wanted_lean() * delta, 0.0, 1.0)
	var quiet := _player != null and _player.gait == MovementRules.Gait.SNEAK and _air <= 0.0 and _spot < 0
	sneak = move_toward(sneak, 1.0 if quiet else 0.0, delta * 6.0)
	_update_seat(delta)
	giant = HeightRules.curve(_shown_height, [0.0, 0.0, 0.0, 0.0, 1.0])
	bulk = MovementRules.by_height(_shown_height, [-1.0, 0.0, 1.0])
	walk_speed = Tuning.SPEED_WALK * HeightRules.speed_mult(_shown_height)
	_update_first_person()
	_face_mirror(delta)
	if _held_frames > 0:
		_held_frames -= 1
		if _held_frames == 0:
			_empty_hands()
	var springy := _stretch.update(delta, Vector3.UP * _shown_height).y
	_apply_height(_shown_height if _first_person else springy)
	super(delta)

func _apply_height(value: float) -> void:
	if absf(value - _measured) < 0.0005:
		return
	_measured = value
	BodyStretch.apply(_skeleton, value)
	rig.measure()
	girth = BodyStretch.girth(value)

func _shape_pose(delta: float) -> void:
	if _dangle_left > 0.0:
		_dangle_left -= delta
		if _dangle_left <= 0.0:
			clips.release(&"caught")
			clips.hold(&"jailed")
	_prank(delta)
	_watch_water()
	_update_look(delta)
	_update_fidget(delta)
	stance = WIDE.get(_emote, 0.0) * clips.weight_of(_emote)
	tremble = 0.0
	if is_instance_valid(_partner):
		tremble = 0.5
	elif _owner_awake:
		tremble = 0.35 * (1.0 - _moving)
	if _sit > 0.0:
		_sit_pose()
	if _talking:
		_talk()
	if _humming:
		_hum()
	var blowing := wind + (_player.outside_push * WIND_FEEL if _player else Vector3.ZERO)
	if blowing.length_squared() > 0.01:
		_brace(blowing)

func _prank(delta: float) -> void:
	if _stun_left > 0.0:
		_stun_left -= delta
		if _stun_left <= 0.0:
			clips.release(&"stunned")
			clips.play(&"come_round")
	if _laugh_in > 0.0:
		_laugh_in -= delta
		if _laugh_in <= 0.0:
			clips.play(&"laugh")
	_jolt.frequency = lerpf(2.3, 1.4, (bulk + 1.0) * 0.5)
	_jolt.update(delta)

## Yüzme gövdeden okunur.
func _watch_water() -> void:
	if _player == null:
		return
	if _player.is_swimming() != _swimming:
		_swimming = _player.is_swimming()
		if _swimming:
			clips.hold(&"swim")
		else:
			clips.release(&"swim")

func _update_look(delta: float) -> void:
	if hide_kind == &"bed":
		look_at_point(_body.global_transform * Vector3(0.0, _standing_height() - 0.2, -5.0))
		return
	if is_instance_valid(_partner):
		var view := _partner_view()
		look_at_point(view.global_transform * view.rig.head_top(view._head_height() * 0.4) if view
				else _partner.global_position + Vector3.UP * (_partner.body_height - 0.2))
		return
	_look_left -= delta
	if _look_left > 0.0 and is_instance_valid(_look_body):
		look_at_point(_face_of(_look_body))
	elif _seated:
		# Sandalyede gövde dönmez, başı oyuncunun baktığı yana döner: karşısındakinin yüzüne.
		var ahead := _seat.origin - _body.global_basis.z * 2.2
		look_at_point(Vector3(ahead.x, _seat.origin.y + 0.75, ahead.z))
	else:
		look_ahead()

## Arkadaşının yüzü; oturanın başı gövdesinin boyundan aşağıdadır.
func _face_of(body: Node3D) -> Vector3:
	var view := _view_of(body)
	return view.seated_eye() if view and view._seated else body.global_position + Vector3.UP * (body.body_height - 0.2)

func _update_fidget(delta: float) -> void:
	var busy := _seated or _moving > 0.0 or crouch > 0.05 or _air > 0.0 or _talking or not clips.is_idle()
	_still = 0.0 if busy else _still + delta
	if _still < FIDGET_AFTER:
		return
	_still = randf_range(-4.0, 0.0)
	var choices: Array[StringName] = [&"fidget_look", &"fidget_scratch"]
	if bulk > 0.35:
		choices.append(&"fidget_back")
	elif bulk < -0.35:
		choices.append(&"fidget_hop")
	clips.play(choices.pick_random())

## Konuşurken ağız oynar, baş ve sol el söze eşlik eder.
func _talk() -> void:
	var flap := absf(sin(_clock * 17.0) * sin(_clock * 6.3 + _seed))
	pose[HumanPose.FACE].y = 0.15 + flap * 0.85
	pose[HumanPose.HEAD] += Vector3(sin(_clock * 6.3) * 5.0 - flap * 5.0, sin(_clock * 2.1) * 6.0, sin(_clock * 3.7) * 4.0)
	var wave := (0.5 + 0.5 * sin(_clock * 4.1)) * (1.0 - _moving) * (1.0 - minf(crouch * 3.0, 1.0))
	HumanPose.blend(pose, HumanPose.L_HAND, Vector3(0.12, -0.35 + 0.12 * sin(_clock * 8.0), 0.55), wave * 0.8)

func _hum() -> void:
	var beat := sin(_clock * TAU * 1.1)
	pose[HumanPose.HEAD] += Vector3(0.0, 0.0, beat * 9.0)
	pose[HumanPose.SPINE] += Vector3(0.0, 0.0, beat * 3.0)
	pose[HumanPose.HIPS].x += beat * 0.03
	pose[HumanPose.FACE] = Vector3(0.55, 0.16, 0.0)

func _brace(blowing: Vector3) -> void:
	var push := motion.root.basis.inverse() * blowing
	var force := clampf(blowing.length() / 10.0, 0.0, 1.0)
	var against := -Vector3(push.x, 0.0, push.z).normalized() * force
	pose[HumanPose.HIPS_TURN] += Vector3(against.z * 14.0, 0.0, -against.x * 14.0)
	pose[HumanPose.SPINE] += Vector3(against.z * 10.0, 0.0, -against.x * 10.0)
	pose[HumanPose.HIPS].y -= 0.10 * force
	for side in 2:
		var flutter := sin(_clock * 21.0 + side) * 0.05
		HumanPose.blend(pose, HumanPose.L_HAND + side, Vector3(-0.1, 0.35 + flutter, 0.45), force * 0.8)

## Eller: arkadaşına uzanma, eşyaya uzanma, kucakta taşıma. Hepsi dünyadaki yeri tutar.
func _place_hands(delta: float) -> void:
	rig.hand_goal_weight[0] = 0.0
	rig.hand_goal_weight[1] = 0.0
	rig.arm_shift[0] = Vector3.ZERO
	rig.arm_shift[1] = Vector3.ZERO
	if is_instance_valid(_partner):
		_reach_partner()
	_place_emote()
	if _sit > 0.0:
		_rest_hands()
	if _carry_box != Vector3.ZERO or clips.is_playing(&"carry"):
		_hold_box()
	_grip = move_toward(_grip, 1.0 if _held_small else 0.0, delta / GRIP_TIME)
	if _grip > 0.0:
		_hold_small()
	if _reach_left > 0.0:
		_reach_left -= delta
	if _reach_left > 0.0 and not (_first_person and _taking and _carry_box != Vector3.ZERO):
		var k := sin(PI * clampf(_reach_left / REACH_TIME, 0.0, 1.0))
		k = smoothstep(0.0, 0.7, k)
		_send_hand(1, _reach_to, k)
	_shut = move_toward(_shut, 1.0 if _shut_spot >= 0 else 0.0, delta / GRIP_TIME)
	if _shut > 0.0:
		_press_shut()
	if _first_person:
		_show_own_hands(delta)

## Emote'taki eller. Kendi gözünden bakan, onları kameranın önünde görür; aynada ise herkesin gördüğü yerde.
func _place_emote() -> void:
	var weight := clips.weight_of(_emote)
	rig.palm_frame = Quaternion.IDENTITY
	if weight <= 0.0:
		return
	if not _first_person or _outward >= 1.0:
		_touch_face(weight)
		return
	_see_emote(weight)
	if _outward <= 0.0:
		return
	# Aynadan başını çevirdi: eller bir yerden ötekine kayar.
	var seen := rig.hand_goal.duplicate()
	var seen_weight := rig.hand_goal_weight.duplicate()
	rig.palm_frame = rig.palm_frame.slerp(Quaternion.IDENTITY, _outward)
	rig.hand_goal_weight.fill(0.0)
	_touch_face(weight)
	for side in 2:
		var kept := seen_weight[side] * (1.0 - _outward)
		var touching := rig.hand_goal_weight[side] * _outward
		if kept + touching > 0.0:
			rig.hand_goal[side] = (seen[side] * kept + rig.hand_goal[side] * touching) / (kept + touching)
		rig.hand_goal_weight[side] = kept + touching
		rig.arm_shift[side] *= _outward

## Yüze ya da öteki ele değen eller her boyda tam yerine gelir.
func _touch_face(weight: float) -> void:
	var hand := 0 if _emote.ends_with(EmoteClips.LEFT) else 1
	var settled := weight * smoothstep(0.10, 0.35, clips.time_of(_emote))
	var head := Transform3D(Basis(rig.turn[HumanRig.HEAD]).scaled_local(Vector3.ONE * _head_height() / BodyStretch.HEAD), rig.at[HumanRig.HEAD])
	match _emote.trim_suffix(EmoteClips.LEFT):
		"nose_thumb":
			var nose := head * NOSE
			_send_wrist(hand, nose, THUMB_TIP, settled)
			# Kolu kısa olanın öteki eli ötekinin önüne yetişmez; iki başparmağı da burnuna, yan yana dayar.
			var stubby := _stubby()
			var beside := Vector3(0.0, 0.01, 0.155).lerp(Vector3(0.05 if hand == 1 else -0.05, 0.0, 0.03), stubby)
			_send_wrist(1 - hand, nose + beside * girth, THUMB_TIP, settled)
		"loser":
			var brow := BROW * Vector3(1.0 if hand == 1 else -1.0, 1.0, 1.0)
			_send_wrist(hand, head * brow, PALM_AT, settled)
		"twerk":
			for side in 2:
				# Bacaklar kollardan sonra çözülür; dizlerin yeri bir önceki karedendir.
				var knee := rig.at[HumanRig.L_LOWER_LEG + 3 * side]
				_send_wrist(side, knee + Vector3(0.0, 0.085, 0.045) * girth, PALM_AT, settled)
		"slow_clap":
			for side in 2:
				var at := pose[HumanPose.L_HAND + side]
				var out := 1.0 - 2.0 * side
				rig.hand_goal[side] = rig.shoulders() + Vector3(out * (0.030 * girth + at.x * rig.arm_length), at.y * rig.arm_length, at.z * rig.arm_length)
				rig.hand_goal_weight[side] = weight

## Kolun kendi kalınlığına göre kısalığı: 1,30 m altında 1, 1,60 m üstünde 0.
func _stubby() -> float:
	return smoothstep(0.42, 0.34, rig.arm_length / girth)

## El, üzerindeki part noktası (sol bileğe göre, girth 1 iken) model uzayındaki point'e gelecek biçimde uzanır.
func _send_wrist(side: int, point: Vector3, part: Vector3, weight: float) -> void:
	var out := 1.0 - 2.0 * side
	var turn := rig.palm_frame * HumanRig.angles(pose[HumanPose.L_PALM + side] * Vector3(1.0, out, out))
	rig.hand_goal[side] = point - turn * (part * Vector3(out, 1.0, 1.0) * girth)
	rig.hand_goal_weight[side] = weight
	# Cücenin kolu burnuna ve alnına az farkla yetişmez; o fark kadar kolu gövdesinin önüne kayar.
	var way := rig.hand_goal[side] - _shoulder_now(side)
	rig.arm_shift[side] = (way - way.limit_length(rig.arm_length * 0.97)).limit_length(ARM_SLIDE * girth) * weight

func _see_emote(weight: float) -> void:
	var camera := get_viewport().get_camera_3d().global_transform
	rig.palm_frame = _looking(camera)
	for side in 2:
		var seen := pose[HumanPose.L_SEEN + side] * Vector3(1.0 - 2.0 * side, 1.0, 1.0) * girth
		rig.hand_goal[side] = global_transform.affine_inverse() * (camera * (Basis(Vector3.UP, PI) * seen))
		rig.hand_goal_weight[side] = weight

## İki avuç kapağın üstünde, omuz genişliğinde durur.
func _press_shut() -> void:
	var way := _shut_grip - global_position
	way = Vector3(way.x, 0.0, way.z).normalized()
	for side in 2:
		var apart := way.cross(Vector3.UP) * (2.0 * side - 1.0) * lerpf(0.11, 0.17, smoothstep(0.6, 1.5, _shown_height)) * girth
		_send_hand(side, _on_leaf(_shut_grip + apart - way * 0.05 * girth), smoothstep(0.0, 1.0, _shut))

## point, kapalı kapağın üstünde bir yer. Kapak oynadıysa o yerin şimdi nerede olduğunu verir.
func _on_leaf(point: Vector3) -> Vector3:
	var leaf: Node3D = null
	for other in _shut_leaves:
		# Dolabın iki kanadından, menteşesi yakın olan.
		if is_instance_valid(other) and (leaf == null or point.distance_squared_to(other.global_position) < point.distance_squared_to(leaf.global_position)):
			leaf = other
	if leaf == null:
		return point
	var closed := leaf.get_parent_node_3d().global_transform * Transform3D(Basis.from_scale(leaf.scale), leaf.position)
	return leaf.global_transform * (closed.affine_inverse() * point)

## point: dünyada. El zaten bir şey tutuyorsa oradan uzanır, oraya döner.
func _send_hand(side: int, point: Vector3, weight: float) -> void:
	var kept := rig.hand_goal_weight[side] * (1.0 - weight)
	if kept + weight <= 0.0:
		return
	rig.hand_goal[side] = (rig.hand_goal[side] * kept + global_transform.affine_inverse() * point * weight) / (kept + weight)
	rig.hand_goal_weight[side] = kept + weight

## İterken ve itilince kollar omuz hizasında kalır, kamera onları görmez; kendi gözünden bakanın elleri kadraja girer.
func _show_own_hands(delta: float) -> void:
	var push := clips.time_of(&"shove")
	var flail := clips.time_of(&"shoved")
	var pushing := smoothstep(0.0, 0.05, push) * (1.0 - smoothstep(0.28, 0.5, push))
	var flailing := smoothstep(0.0, 0.08, flail) * (1.0 - smoothstep(0.55, 0.85, flail))
	var holding := _shut_spot >= 0 or is_instance_valid(_partner)
	_low_hands = move_toward(_low_hands, 1.0 if holding else 0.0, delta / GRIP_TIME)
	_own_shift = Vector3.ZERO
	var mirrored := _outward if clips.weight_of(_emote) > 0.0 else 0.0
	var showing := clips.weight_of(_emote) * (1.0 - mirrored)
	if pushing + flailing + _low_hands + showing <= 0.0:
		return
	var camera := get_viewport().get_camera_3d().global_transform
	var neck := rig.at[HumanRig.HEAD]
	var eye := Vector3(0.0, camera.origin.y - global_position.y, neck.z + NECK_BACK * girth)
	var above := maxf(neck.y - (eye.y - NECK_DROP * girth), 0.0)
	if _low_hands > 0.0:
		_own_shift = Vector3(0.0, -above, NECK_LEAN * girth * smoothstep(1.9, 1.2, _shown_height)) * _low_hands
		for side in 2:
			rig.hand_goal[side] = rig.hand_goal[side].lerp(_below_sight(side, eye), _low_hands)
	if pushing + flailing + showing > 0.0:
		var down := global_transform.basis.inverse() * -camera.basis.y
		var near := maxf(view_scale(), girth * OPEN_PALM)
		for side in 2:
			var out := 2.0 * side - 1.0
			if flailing > 0.0:
				var turn := flail * 16.5 + PI * side
				_send_hand(side, camera * (Vector3(out * 0.30, -0.14 + 0.14 * sin(turn), -0.42 + 0.08 * cos(turn)) * near), flailing)
			if pushing > 0.0:
				_send_hand(side, camera * (Vector3(out * 0.14, -0.22, -0.30 - 0.24 * smoothstep(0.02, 0.09, push)) * near), pushing)
			var lent := _lend_arm(side, down) * rig.hand_goal_weight[side]
			rig.arm_shift[side] = lent if pushing + flailing > 0.0 else lent.lerp(rig.arm_shift[side], mirrored)
	rig.shift(_own_shift)

## Kollar çözülmeden önce omzun yeri. rig.shoulder_joint bir önceki kareden ve o karenin kaymasıyla kalmadır.
func _shoulder_now(side: int) -> Vector3:
	return rig.shoulders() + rig.turn[HumanRig.CHEST] * Vector3((1.0 - 2.0 * side) * 0.19 * girth, 0.0, 0.0)

## Kısanın kolu göz hizasına yetişmez: gövdesi ekranı kapatmasın diye yalnızca kolu, kökünden ne kadar kayacak.
## Kol ne kadar kısa kalırsa o kadar aşağıdan gelir; omzu kadraja girmez.
func _lend_arm(side: int, down: Vector3) -> Vector3:
	var shoulder := _shoulder_now(side) + _own_shift
	var back := shoulder - rig.hand_goal[side]
	var reach := rig.arm_length * 0.95
	var lacking := 1.0 - reach / maxf(back.length(), reach)
	return rig.hand_goal[side] + (back.normalized() + down * lacking * 1.6).normalized() * minf(back.length(), reach) - shoulder

## Kapağa ya da arkadaşına uzanan el, göze yakınsa görüşün alt köşesine iner. Kolu yetişmiyorsa, bakınca
## tuttuğu yerle üst üste gelen noktada durur. eye: gövdenin eksenlerinde.
func _below_sight(side: int, eye: Vector3) -> Vector3:
	var out := 1.0 - 2.0 * side
	var from := _shoulder_now(side) + _own_shift
	var reach := rig.arm_length * 0.95
	var near := smoothstep(0.75, 0.4, (minf(rig.hand_goal[side].z, from.z + reach) - eye.z) / girth)
	eye += Vector3(out * HAND_SIZE.x, -HAND_SIZE.y, 0.0) * girth * near
	var way := rig.hand_goal[side] - eye
	# Uzun arkadaşına uzanan el neredeyse dümdüz yukarı gider ve gözün dibinde kalırdı; öne uzanır.
	way.z = maxf(way.z, 0.05 if _shut > 0.0 else reach * near)
	way.x = lerpf(way.x, out * maxf(absf(way.x), LOW_HANDS * way.z), near)
	way.y = lerpf(way.y, minf(way.y, -LOW_HANDS * way.z), near)
	# eye + way * k ile omuzun arası kolun boyu olsun; bakış çizgisi kola hiç yetişmiyorsa en yakın yeri.
	var gap := eye - from
	var along := -gap.dot(way) / way.length_squared()
	var spare := along * along - (gap.length_squared() - reach * reach) / way.length_squared()
	return eye + way * clampf(along + sqrt(maxf(spare, 0.0)), 0.0, 1.0)

func _partner_view() -> ThiefView:
	return _view_of(_partner)

static func _view_of(body: Node3D) -> ThiefView:
	for child in body.get_children():
		if child is ThiefView:
			return child
	return null

## Kısa arkadaşına eğilme: elleri onunkilere yetişsin diye ne kadar çömelmesi gerektiği, dik boyunun payı olarak.
## Kendi gözünden bakan eğilmez: kamerası gövdeyle inmez, sırtının içinde kalırdı.
func _wanted_stoop() -> float:
	if _first_person or _seated:
		return 0.0
	if _shut_spot >= 0:
		return _stoop_to(_shut_grip, rig.arm_length * 0.9)
	var view := _partner_view() if is_instance_valid(_partner) else null
	if view == null:
		return 0.0
	return _stoop_to(view.global_transform * view.rig.shoulders(), (rig.arm_length + view.rig.arm_length) * 0.9)

## Omuzları, reach uzunluğundaki kolla o noktaya yetişsin diye.
func _stoop_to(point: Vector3, reach: float) -> float:
	var above := global_position.y + _shown_height - _head_height() - 0.1 * girth - point.y
	# Kollar aradaki yükseklik farkına yetiyorsa kimse eğilmez; yetmiyorsa eller buluşana kadar inilir.
	var needed := smoothstep(0.06, 0.2, (above - reach) / _shown_height)
	# Eğilince omuzlar öne de gider; aradaki yolun bir bölümü böyle kapanır.
	var apart := Vector2(point.x - global_position.x, point.z - global_position.z).length() * 0.7
	var covered := sqrt(maxf(reach * reach - apart * apart, 0.0))
	return clampf((above - covered) / _shown_height, 0.0, STOOP_MAX) * needed

## Uzanmanın saniyelik değişimi: eller buluşana kadar gövde arkadaşa yatar, buluşunca orada kalır.
func _wanted_lean() -> float:
	var view := _partner_view() if is_instance_valid(_partner) and not _first_person and not _seated else null
	if view == null:
		return -3.0
	var apart := (global_transform * rig.shoulders()).distance_to(view.global_transform * view.rig.shoulders())
	var missing := apart - PALM * (girth + view.girth) - (rig.arm_length + view.rig.arm_length) * 0.93
	return clampf(missing / rig.arm_length * 8.0, -3.0, 3.0)

## Eğilen, alırken de öne yatar; "receive" hareketi tek başına göğsü geriye atar.
func _after_clips() -> void:
	_jolt_pose()
	if _grip > 0.0:
		HumanPose.put_fingers(pose, 1, _holding.fingers(girth), _grip)
		pose[HumanPose.R_PALM] = _holding.palm(_held_frame())
		pose[HumanPose.R_LITTLE].z = _grip
	var showing := clips.weight_of(_emote)
	var seen_whole := _outward if _first_person else 1.0
	if showing > 0.0:
		_stand_straight(showing * (1.0 - seen_whole))
	if _emote.begins_with("loser"):
		# Cücenin eli alnına yetişmez; başını eline yatırır.
		var toward := -1.0 if _emote.ends_with(EmoteClips.LEFT) else 1.0
		pose[HumanPose.HEAD].z = lerpf(pose[HumanPose.HEAD].z, toward * 38.0 + pose[HumanPose.HEAD].z * 0.3, _stubby() * showing * seen_whole)
	if clips.is_playing(&"shove"):
		_aim_shove()
	if _first_person and _shut > 0.0:
		_stand_straight(_shut)
	if _lean_in > 0.0:
		pose[HumanPose.HIPS].z += LEAN_HIPS * _lean_in
		pose[HumanPose.HIPS_TURN].x += LEAN_IN.x * _lean_in
		pose[HumanPose.SPINE].x += LEAN_IN.y * _lean_in
		pose[HumanPose.CHEST].x += LEAN_IN.z * _lean_in
		pose[HumanPose.HEAD].x -= (LEAN_IN.x + LEAN_IN.y) * 0.5 * _lean_in
	if _stoop <= 0.0:
		return
	var share := _stoop / STOOP_MAX
	pose[HumanPose.HIPS].z = maxf(pose[HumanPose.HIPS].z, STOOP_BACK * share)
	pose[HumanPose.HIPS_TURN].x = maxf(pose[HumanPose.HIPS_TURN].x, STOOP_BOW.x * share)
	pose[HumanPose.SPINE].x = maxf(pose[HumanPose.SPINE].x, STOOP_BOW.y * share)
	pose[HumanPose.CHEST].x = maxf(pose[HumanPose.CHEST].x, STOOP_BOW.z * share)

func _jolt_pose() -> void:
	var tilt := Vector3(_jolt.value.z, 0.0, -_jolt.value.x)
	pose[HumanPose.HIPS_TURN] += tilt * JOLT.y
	pose[HumanPose.SPINE] += tilt * JOLT.x * 0.5
	pose[HumanPose.CHEST] += tilt * JOLT.x * 0.5
	pose[HumanPose.HEAD] += tilt * JOLT.x * 0.6

## Cüce devin dizini, dev cücenin başını iter: kollar arkadaşının göğsüne döner, aşağı iterken bel de eğilir.
func _aim_shove() -> void:
	var k := smoothstep(0.55, 0.25, clips.time_of(&"shove"))
	if _first_person:
		_stand_straight(k)
		return
	var turn := Basis(Vector3.RIGHT, -_shove_pitch * k)
	for side in 2:
		pose[HumanPose.L_HAND + side] = turn * pose[HumanPose.L_HAND + side]
	var down := maxf(-_shove_pitch, 0.0) * k
	pose[HumanPose.SPINE].x += down * 22.0
	pose[HumanPose.CHEST].x += down * 18.0

## Kendi gözünden boyun kameranın altında sabittir; öne eğilince omuzlar geride kalır ve eller kadraja yetişmez.
func _stand_straight(weight: float) -> void:
	for channel: int in [HumanPose.HIPS_TURN, HumanPose.SPINE, HumanPose.CHEST]:
		pose[channel].x *= 1.0 - weight

## Eller, iki arkadaşın omuzları arasında avuç avuca buluşur; kolu uzun olan daha çok uzanır.
## Arkadaşın görüntüsü yoksa (deneme gövdesi) göğsüne doğru uzanır.
func _reach_partner() -> void:
	var inverse := global_transform.affine_inverse()
	var view := _partner_view()
	var mine := rig.shoulders()
	var arm := rig.arm_length
	var beat := sin(_clock * 13.0)
	var target: Vector3 = inverse * (_partner.global_position + Vector3.UP * _partner.body_height * 0.62)
	var apart := 0.10 * girth
	if view:
		var theirs: Vector3 = inverse * (view.global_transform * view.rig.shoulders())
		var between := maxf(mine.distance_to(theirs) - PALM * (girth + view.girth), 0.0)
		var far := clampf(between * arm / (arm + view.rig.arm_length), arm * 0.3, arm * 0.97)
		target = mine + mine.direction_to(theirs) * far * (0.97 + 0.03 * beat)
		apart = 0.10 * minf(girth, view.girth)
	for side in 2:
		var out := 1.0 - 2.0 * side
		var from := mine + Vector3(out * 0.19 * girth, 0.0, 0.0)
		var way: Vector3 = target + Vector3(out * apart, 0.0, 0.0) - from
		if view:
			rig.hand_goal[side] = from + way.limit_length(arm * 0.97)
		else:
			rig.hand_goal[side] = from + way.normalized() * arm * (0.90 + 0.05 * beat * out)
		rig.hand_goal_weight[side] = 1.0 if view else 0.75

## Küçük eşya sağ elde, göğsün önünde durur; yürürken kolla birlikte sallanmaz.
func _hold_small() -> void:
	var weight := smoothstep(0.0, 1.0, _grip)
	rig.hand_goal[1] = rig.shoulders() + Vector3(-0.17 * girth, -0.45 * rig.arm_length, 0.60 * rig.arm_length)
	if _first_person:
		var camera := get_viewport().get_camera_3d().global_transform
		var seen := global_transform.affine_inverse() * camera * _holding.held_at(_held_seen)
		rig.palm_frame = _looking(camera)
		rig.hand_goal[1] = seen * _holding.in_hand(girth).affine_inverse().origin
		rig.arm_shift[1] = _lend_arm(1, global_transform.basis.inverse() * -camera.basis.y) * weight
	rig.hand_goal_weight[1] = weight

## Tutulan yerin yönü, PALM açılarının ekseninde (`HumanRig.palm_frame`).
func _held_frame() -> Basis:
	return (Basis(Vector3.UP, PI) * _holding.held_at(_held_seen).basis).orthonormalized() if _first_person else _holding.worn()

## Kameranın baktığı yöne dönük eksenler, model uzayında. Kameranın önü -Z'dir, modelin önü +Z.
func _looking(camera: Transform3D) -> Quaternion:
	return (global_transform.basis.inverse() * camera.basis * Basis(Vector3.UP, PI)).get_rotation_quaternion()

## Kendi gözünden eşyanın bağlı olduğu yer. Küçük eşya bakışla birlikte döner; kucaktaki (level) yukarı aşağı
## bakınca yerinde kalır, yalnızca gövdeyle döner.
func _seen_from(level: bool) -> Transform3D:
	var camera := get_viewport().get_camera_3d().global_transform
	return Transform3D(global_transform.basis.orthonormalized(), camera.origin) if level else camera

func _hold_box() -> void:
	var middle := rig.at[HumanRig.CHEST] + Vector3(0.0, -0.10 * rig.leg_length, 0.24 * girth + _carry_box.z * 0.5)
	if _first_person and _held_frames > 0:
		var seen := _seen_from(true) * _held_seen
		middle = global_transform.affine_inverse() * (seen.origin + Vector3.UP * _carry_box.y * 0.5)
	var grip := middle.y - minf(_carry_box.y * 0.2, 0.15 * girth)
	middle.y = maxf(middle.y, _carry_box.y * 0.5 + 0.08)  # sarkaçlı saat gibi uzun eşya yere batmaz
	carry_anchor.position = middle
	for side in 2:
		var out := 1.0 - 2.0 * side
		rig.hand_goal[side] = Vector3(middle.x + out * (_carry_box.x * 0.5 + 0.03 * girth), grip, middle.z - 0.04)
		rig.hand_goal_weight[side] = 1.0

# --- Birinci şahıs ---

func _update_first_person() -> void:
	var camera := get_viewport().get_camera_3d()
	var mine := camera != null and _body.is_ancestor_of(camera) and not seen_from_outside(camera)
	if mine != _first_person:
		_first_person = mine
		_refresh_first_person()

## Aynadaki yüzüne el hareketi yapan, kendini herkesin gördüğü gibi görür: eli burnuna değer, kameranın önünü kapatmaz.
## Elinde eşya varsa eşya elsiz kalmasın diye elleri önünde durur.
func _face_mirror(delta: float) -> void:
	var showing := clips.weight_of(_emote) > 0.0
	var goal := 1.0 if before_mirror and not _held_small and _carry_box == Vector3.ZERO else 0.0
	_outward = move_toward(_outward, goal, delta / GRIP_TIME) if showing else goal
	if _headless:
		_headless.visible = _first_person and not (showing and _outward > 0.5)

## Bütün gövdeyle yapılan emote'ta kamera oyuncunun arkasına çıkar; o sırada başı ve şapkası da görünür.
## Saklanırken kamera gövdenin önündedir ama gövde gizlidir; o hâlâ kendi gözüdür.
func seen_from_outside(camera: Camera3D) -> bool:
	var away := camera.global_position - (seated_eye() if _seated else _body.global_position)
	return _spot < 0 and Vector2(away.x, away.z).length() > OUTSIDE * girth

## Kameranın içinde kaldığı baş görünmez, ama gölgesi yerinde durur.
func _refresh_first_person() -> void:
	if _first_person and _headless == null:
		_make_headless()
	var seen := REFLECTED if _first_person else 1
	_mesh.layers = seen
	if _headless:
		_headless.visible = _first_person
	if face:
		face.set_layers(seen)
	if _hat_node:
		for part: GeometryInstance3D in _hat_node.find_children("*", "GeometryInstance3D"):
			part.layers = seen

func _make_headless() -> void:
	if _headless_mesh == null:
		_headless_mesh = _without_bone(_mesh.mesh, _mesh.skin, &"Head")
	_headless = MeshInstance3D.new()
	_headless.mesh = _headless_mesh
	_headless.skin = _mesh.skin
	_headless.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_headless.layers = OWN_EYES
	_skeleton.add_child(_headless)
	_headless.skeleton = _headless.get_path_to(_skeleton)
	set_color(color)

## Duvara yapışık oyuncunun eli duvarın içinde kalırdı; emote sürerken kendi gövdesi duvardan önce çizilir.
func _keep_hand_in_front() -> void:
	if _headless == null:
		return
	var depth := 1.0 - NEARER * clips.weight_of(_emote) if _first_person else 1.0
	if not is_equal_approx(depth, _drawn_depth):
		_drawn_depth = depth
		for i in _headless_mesh.get_surface_count():
			(_headless.get_active_material(i) as StandardMaterial3D).z_clip_scale = depth

## Köşeleri bütünüyle verilen kemiğe bağlı üçgenler çıkarılmış kopya.
static func _without_bone(mesh: Mesh, skin: Skin, bone: StringName) -> ArrayMesh:
	var out := ArrayMesh.new()
	var bind := -1
	for i in skin.get_bind_count():
		if skin.get_bind_name(i) == bone:
			bind = i
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var per := bones.size() / vertices.size()
		var kept := PackedInt32Array()
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for t in range(0, indices.size(), 3):
			var all := true
			for k in 3:
				var share := 0.0
				for w in per:
					var slot := indices[t + k] * per + w
					if bones[slot] == bind:
						share += weights[slot]
				all = all and share > 0.5
			if not all:
				kept.append_array([indices[t], indices[t + 1], indices[t + 2]])
		if kept.is_empty():
			kept.append_array([0, 0, 0])
		arrays[Mesh.ARRAY_INDEX] = kept
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var material := mesh.surface_get_material(surface).duplicate() as StandardMaterial3D
		material.use_z_clip_scale = true  # hep açık durur, emote başlarken yeni gölgelendirici derlenmesin
		out.surface_set_material(surface, material)
	return out

## Birinci şahısta boyun, kameranın biraz arkasında durur; aşağı bakınca kendi gövdesini görür.
func _place_root(root: Transform3D) -> Transform3D:
	if _seated:
		root = _seat_root()
		if _first_person:
			return root
	if hide_kind == &"bed":
		# Yatağın altında dönülmez: gövdesi düz yatar, bakındıkça yalnızca başı döner.
		root.basis = Basis(Vector3.UP, _spot_yaw + PI)
	if not _first_person or rig == null:
		if _slide_left <= 0.0 or root.origin.distance_to(_slide_from.origin) > SLIDE_FAR:
			return root
		var k := smoothstep(0.0, 1.0, _slide_left / SLIDE_TIME)
		return root.interpolate_with(_slide_from, k).translated(Vector3.UP * sin(PI * k) * 0.12)
	return root.translated_local(Vector3.BACK * -(rig.at[HumanRig.HEAD].z - _own_shift.z + NECK_BACK * girth))
