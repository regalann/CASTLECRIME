class_name HandGrip
extends RefCounted
## Sağ elin küçük bir eşyayı tutuşu: hangi duruşla, eşyanın neresinden. Eşyaların kendi yerleri `ItemGrips` tablosundadır.

enum Kind {
	PALM,   ## açık avucun üstünde durur: kutu, küre, taç
	FIST,   ## sapı yumruğun içinden geçer, ucu öne yatar: asa, kılıç
	STEM,   ## ayağı ya da kulpu yumruğun içindedir, eşya dik durur: kadeh, şamdan, sürahi
	PINCH,  ## yassı eşyanın kenarı başparmakla öteki parmakların arasındadır: tablo, harita
	TIPS,   ## incecik eşya parmak uçlarındadır: dart oku
}

## Tutulan yerin durduğu yer ve yönü, bakanın eksenlerinde (+X sol, +Y yukarı, +Z ileri).
## Kendi gözünden kameraya göre, `ThiefView.view_scale()` 1 iken.
static var _seen: Array[Transform3D] = [
	_frame(Vector3(-0.35, -0.39, 0.63), Vector3.UP, Vector3(0.35, 0.0, 1.0)),
	_frame(Vector3(-0.33, -0.35, 0.60), Vector3(0.20, 1.0, 0.28), Vector3(0.45, 0.0, 1.0)),
	_frame(Vector3(-0.35, -0.34, 0.62), Vector3(0.04, 1.0, 0.06), Vector3(0.45, 0.0, 1.0)),
	_frame(Vector3(-0.32, -0.33, 0.60), Vector3(0.08, 1.0, 0.10), Vector3(0.10, 0.0, -1.0)),
	_frame(Vector3(-0.20, -0.125, 0.58), Vector3(0.0, 0.0, -1.0), Vector3(0.15, 1.0, 0.25)),
]
## Dışarıdan bakınca gövdeye göre yönü; yerini kol belirler.
static var _worn: Array[Basis] = [
	_frame(Vector3.ZERO, Vector3.UP, Vector3(0.45, 0.0, 1.0)).basis,
	_frame(Vector3.ZERO, Vector3(0.05, 1.0, 0.34), Vector3(0.40, 0.0, 1.0)).basis,
	_frame(Vector3.ZERO, Vector3(0.0, 1.0, 0.06), Vector3(0.40, 0.0, 1.0)).basis,
	_frame(Vector3.ZERO, Vector3(0.10, 1.0, 0.10), Vector3(0.0, 0.0, 1.0)).basis,
	_frame(Vector3.ZERO, Vector3(0.0, 0.0, -1.0), Vector3(0.15, 1.0, 0.25)).basis,
]
## Yumruğun sıktığı sapın yarıçapına göre [yarıçap, parmakların kapanması, sapın bileğe uzaklığı, avucun altına inişi].
const SQUEEZE: Array[Vector4] = [
	Vector4(0.006, 0.96, 0.117, 0.032), Vector4(0.012, 0.88, 0.115, 0.034), Vector4(0.018, 0.78, 0.113, 0.036),
	Vector4(0.026, 0.66, 0.111, 0.040), Vector4(0.036, 0.55, 0.108, 0.048), Vector4(0.050, 0.42, 0.104, 0.060),
]
## Kendi gözünden eşyanın tabanı bundan aşağı inmez, ekranın altında kalmasın diye el yükselir.
const LOWEST := -0.44
const THICK := 0.021   # m, yarıçapı bundan kalın sapın çevresini başparmak dolanamaz, boyunca uzanır
const AROUND := Vector3(86, 18, 8)
const ALONG := Vector3(86, -52, 42)
const CUP: Array[Vector3] = [Vector3(0.15, 0.13, 0.15), Vector3(0.20, 0.55, 0), Vector3(16, -6, 6)]
const CLIP: Array[Vector3] = [Vector3(0.03, 0.03, 0.04), Vector3(0.08, 0.25, 0), Vector3(76, 0, 0)]
const PICK: Array[Vector3] = [Vector3(0.66, 0.64, 0.74), Vector3(0.84, 0, 0), Vector3(92, 0, -4)]
const TIPPED := Vector3(0.140, 0.074, 0.010)    # parmak uçlarının buluştuğu yer
const CUPPED := Vector3(0.100, 0.034, 0.004)    # avuca değen yer: bilekten parmaklara, avucun altına, başparmağa
const CLIPPED := Vector3(0.106, 0.026, 0.018)   # sıkışan kenar, eşya incecikken

var kind := Kind.PALM
## Eşyanın eksenlerinde tutulan yer. PALM: avuca değen nokta; +Y yukarı, +Z parmakların yönü.
## FIST, STEM, TIPS: sapın eldeki ortası; +Y sap boyunca başparmağın yönü, +Z parmakların yönü, +X avucun baktığı yön.
## PINCH: sıkışan kenarın ortası; +Y parmakların yönü, +Z eşyanın yüzü.
var at := Transform3D.IDENTITY
var radius := 0.0      # m, yumruktaki sapın yarıçapı; PINCH: sıkışan kenarın kalınlığının yarısı
## Tutan kendi gözünden bakarken eşya, tutulan yerin +Y'si çevresinde bu kadar döner (radyan): yüzünü o da görsün.
var turned := 0.0
## Eşyanın tutulan yerden aşağı uzanan boyu, m.
var below := 0.0

func _init(p_kind := Kind.PALM, p_at := Transform3D.IDENTITY, p_radius := 0.0, p_turned := 0.0, p_below := 0.0) -> void:
	kind = p_kind
	at = p_at
	radius = p_radius
	turned = p_turned
	below = p_below

## Eşya `size` katı büyüklükte görünürken.
func scaled(size: float) -> HandGrip:
	return HandGrip.new(kind, Transform3D(at.basis, at.origin * size), radius * size, turned, below * size)

## Kendi gözünden: eşyanın kameraya göre yeri. `near`: `ThiefView.view_scale()`.
func seen(near: float) -> Transform3D:
	var frame := _seen[kind]
	frame.origin.y = maxf(frame.origin.y, LOWEST + below / near)
	frame.origin *= near
	return Transform3D(Basis(Vector3.UP, PI)) * frame * Transform3D(Basis(Vector3.UP, turned)) * at.affine_inverse()

## `seen` ile konan eşyanın tutulduğu yer.
func held_at(item: Transform3D) -> Transform3D:
	return item * at * Transform3D(Basis(Vector3.UP, -turned))

## Dışarıdan bakınca tutulan yerin gövdeye göre yönü.
func worn() -> Basis:
	return _worn[kind]

## Tutulan yerin sağ bileğe göre yeri; el kolları yana açık duruştayken, model eksenlerinde.
func in_hand(girth: float) -> Transform3D:
	match kind:
		Kind.FIST, Kind.STEM:
			var hold := _squeeze(radius / girth)
			return Transform3D(Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT), Vector3(-hold.z, -hold.w, 0.0) * girth)
		Kind.TIPS:
			return Transform3D(Basis(Vector3.DOWN, Vector3.BACK, Vector3.LEFT), TIPPED * Vector3(-1, -1, 1) * girth)
		Kind.PINCH:
			var thick := Vector3(radius * 0.6, radius, 0.0) / girth
			return Transform3D(Basis(Vector3.BACK, Vector3.LEFT, Vector3.DOWN), (CLIPPED + thick) * Vector3(-1, -1, 1) * girth)
	return Transform3D(Basis(Vector3.FORWARD, Vector3.DOWN, Vector3.LEFT), Vector3(-CUPPED.x, -CUPPED.y, CUPPED.z) * girth)

## Tutulan yerin yönünden sağ elin PALM açısı.
func palm(frame: Basis) -> Vector3:
	var hand := frame * in_hand(1.0).basis.inverse()
	var way := hand * Vector3.LEFT
	var faces := hand * Vector3.DOWN
	return HumanPose.facing(way * Vector3(-1, 1, 1), faces * Vector3(-1, 1, 1))

func fingers(girth: float) -> Array[Vector3]:
	match kind:
		Kind.FIST, Kind.STEM:
			var shut := _squeeze(radius / girth).y
			var loose := 0.06 * smoothstep(0.9, 0.5, shut)
			return [Vector3(shut, shut, shut + loose * 0.4), Vector3(shut + loose, 0.0, 0.0), AROUND if radius / girth < THICK else ALONG]
		Kind.TIPS:
			return PICK
		Kind.PINCH:
			var thick := smoothstep(0.010, 0.040, radius / girth)
			return [CLIP[0], CLIP[1], CLIP[2] + Vector3(18, -25, 30) * thick]
	return CUP

static func _squeeze(thick: float) -> Vector4:
	for i in range(1, SQUEEZE.size()):
		if thick <= SQUEEZE[i].x:
			return SQUEEZE[i - 1].lerp(SQUEEZE[i], clampf(inverse_lerp(SQUEEZE[i - 1].x, SQUEEZE[i].x, thick), 0.0, 1.0))
	return SQUEEZE[-1]

## up: tutulan yerin +Y'si; ahead ona dik kısmıyla +Z'si.
static func _frame(origin: Vector3, up: Vector3, ahead: Vector3) -> Transform3D:
	up = up.normalized()
	var side := up.cross(ahead).normalized()
	return Transform3D(Basis(side, up, side.cross(up)), origin)
