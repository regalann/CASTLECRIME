class_name OutsideCamera
extends Camera3D
## Bütün gövdeyle yapılan hareketlerde (twerk, tavuk) oyuncunun kendini gördüğü kamera. Gözden çıkar, arkasına geçer,
## fareyle çevresinde döner, hareket bitince göze döner. Göz (PlayerRig.camera) yerinde kalır: nişan ve gövdenin
## yönü değişmez.

const MOVE_TIME := 0.5       # sn, çıkış ve dönüş
const DISTANCE := 1.4        # gövdenin yüksekliğinin katı
const MIDDLE := 0.55         # gövdenin yüksekliğine oranı; kamera bu noktanın çevresinde döner
const FIRST_PITCH := -12.0   # derece; önce biraz yukarıdan bakar
const PITCH_RANGE := Vector2(-70.0, 30.0)  # derece, aşağı ve yukarı
## Derece. Arkası duvarsa sırayla öteki yanlar denenir; hiçbiri boş değilse en boşu seçilir.
const SIDES: Array[float] = [0.0, 35.0, -35.0, 70.0, -70.0, 110.0, -110.0, 180.0]
const ROOMY := 0.7           # yolun bu kadarı boşsa o yan yeter
const PROBE := 0.12          # m, duvara ve tavana bundan çok yaklaşmaz
const RETREAT := 1.5         # /sn; arkası açılınca yolun kaçta kaçını bir saniyede alır
const HEAD_OUT := 0.45       # m, normal ende: gövdenin ekseninden yatayda bu kadar uzaktayken kendi kafasını da görür

var _shown := false
var _out := 0.0              # 0 gözde, 1 yerinde
var _turn := Vector2.ZERO    # radyan, dünyada: yukarı-aşağı, sağ-sol
var _distance := 0.0
var _far := false
var _probe := SphereShape3D.new()

func _ready() -> void:
	_probe.radius = PROBE

func show_body(on: bool) -> void:
	_shown = on

## Fare artık oyuncunun çevresinde mi döndürüyor? Dönüş yolunda yine kendi başını çevirir.
func is_shown() -> bool:
	return _shown

## Kafanın dışına çıktı: elindeki eşya artık avucunda, başkalarının gördüğü gibi görünür. Kendi kafasını da aynı
## uzaklıkta ThiefView açar.
func is_far() -> bool:
	return _far

## turn: radyan; x sağa, y yukarı.
func orbit(turn: Vector2) -> void:
	_turn.y = wrapf(_turn.y - turn.x, -PI, PI)
	_turn.x = clampf(_turn.x + turn.y, deg_to_rad(PITCH_RANGE.x), deg_to_rad(PITCH_RANGE.y))

## Her çizim karesinde, göz yerini aldıktan sonra. middle: çevresinde döneceği nokta.
func follow(eye: Camera3D, body: PlayerBody, middle: Vector3, delta: float) -> void:
	if not _shown and _out <= 0.0:
		return
	var reach := body.body_height * DISTANCE
	if _out <= 0.0:
		_turn = _roomiest(middle, body.global_rotation.y, reach)
		_distance = _room(middle, _turn, reach)
		make_current()
	_out = move_toward(_out, 1.0 if _shown else 0.0, delta / MOVE_TIME)
	if _out <= 0.0:
		_far = false
		if current:
			eye.make_current()
		return
	_distance = minf(_room(middle, _turn, reach), _distance + reach * RETREAT * delta)
	var k := 1.0 - pow(1.0 - _out, 2.0)  # kafanın içinden hızla geçer: orada kendi başı görünmez
	var look := eye.global_rotation
	look = Vector3(lerp_angle(look.x, _turn.x, k), lerp_angle(look.y, _turn.y, k), lerp_angle(look.z, 0.0, k))
	global_transform = Transform3D(Basis.from_euler(look), eye.global_position.lerp(middle + _back(_turn) * _distance, k))
	fov = eye.fov
	var aside := global_position - body.global_position
	_far = Vector2(aside.x, aside.z).length() > HEAD_OUT * BodyStretch.girth(body.height)

func _roomiest(middle: Vector3, facing: float, reach: float) -> Vector2:
	var best := Vector2.ZERO
	var most := -1.0
	for side in SIDES:
		var turn := Vector2(deg_to_rad(FIRST_PITCH), wrapf(facing + deg_to_rad(side), -PI, PI))
		var room := _room(middle, turn, reach)
		if room > most:
			best = turn
			most = room
		if room >= reach * ROOMY:
			break
	return best

## O yana doğru, kameranın duvara değmeden gidebildiği yol (m).
func _room(middle: Vector3, turn: Vector2, reach: float) -> float:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.transform.origin = middle
	query.motion = _back(turn) * reach
	query.collision_mask = BodyTuning.SOLID
	return get_world_3d().direct_space_state.cast_motion(query)[0] * reach

static func _back(turn: Vector2) -> Vector3:
	return Basis.from_euler(Vector3(turn.x, turn.y, 0.0)).z
