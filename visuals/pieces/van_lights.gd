class_name VanLights
extends Node3D
## Kaçış kamyonetinin ışıkları. Kasasının ağzındaki lamba hep yanar: karanlık avluda eşyaların konacağı yer uzaktan seçilir.
## Günün hedefi dolunca kasasından konfeti fışkırır, motoru çalışır; farları yanar, egzozu tüter.

## Modelin kendi eksenlerinde; +Z kamyonetin önü.
const HEADLIGHT := Vector3(0.563, 0.863, 2.218)
const LENS := Vector3(0.158, 0.116, 0.158)      # m, farın camını örten ışığın yarı boyları; göz kapağının altında kalır
const SPLAY := 0.10                             # radyan, gözler hafifçe dışa bakar
const BEAM_AHEAD := 0.12                        # m, huzme camın önünden çıkar
const TAIL := Vector3(0.94, 0.98, -2.66)
## Kasanın ağzını arkadan aydınlatır. Kapıların dibinde dursaydı kapalıyken boyalarını bembeyaz yakardı.
const CARGO_LAMP := Vector3(0.0, 2.7, -4.6)
const CONFETTI := Vector3(0.7, 2.35, -2.75)     # kasanın ağzının iki yanı
const CAB_LAMP := Vector3(0.30, 1.72, 1.36)     # ön camın üstünde; şoförün yüzü gece seçilsin
const CAB_SEEN := 16.0                          # m, buradan sonra söner
const EXHAUST := Vector3(-1.05, 0.285, -2.14)   # yandan tüter, kasanın önünü kapatmaz

## Kasanın ağzındaki lamba.
var cargo: OmniLight3D

## Şoförün başının üstündeki lamba.
var cab: OmniLight3D

var _driving := false
var _engine := Node3D.new()
var _smoke := Particles.smoke(8, 1.7, 0.75, Color(0.82, 0.84, 0.90, 0.20))

func _ready() -> void:
	add_child(_engine)
	_engine.hide()
	cargo = _lamp(self, CARGO_LAMP, Color("ffd9a0"), 8.0, 3.0)
	cab = _lamp(self, CAB_LAMP, Color("ffcf94"), 1.5, 0.9)
	cab.distance_fade_enabled = true
	cab.distance_fade_begin = CAB_SEEN
	cab.distance_fade_length = CAB_SEEN * 0.4
	for side: float in [-1.0, 1.0]:
		_lamp(self, TAIL * Vector3(side, 1, 1), Color("ff3a26"), 1.8, 0.5)
		_beam(side)
	var m: ParticleProcessMaterial = _smoke.process_material
	m.direction = Vector3(-1, 0.25, -0.35)
	m.spread = 12.0
	m.initial_velocity_min = 0.7
	m.initial_velocity_max = 1.1
	m.gravity = Vector3(0, 0.5, 0)
	_smoke.position = EXHAUST
	_smoke.visibility_range_end = 40.0
	_engine.add_child(_smoke)
	EventBus.loot_total_changed.connect(_on_loot_total)

func _on_loot_total(total: int, quota: int) -> void:
	if _driving:
		return
	var enough := total >= quota
	if enough and not _engine.visible:
		for side: float in [-1.0, 1.0]:
			Particles.confetti(self, to_global(CONFETTI * Vector3(side, 1, 1)), 70, (global_basis * Vector3(side * 0.45, 1.0, -0.55)).normalized(), 9.0)
	_engine.visible = enough

## Hedef beklenmeden yola çıkar: farlar yanar, egzoz arkada ince bir iz bırakır.
func drive() -> void:
	_driving = true
	_engine.show()
	_smoke.amount = 40
	_smoke.lifetime = 0.8
	_smoke.transparency = 0.6

## Farları açık, motoru susuk bekler.
func wait() -> void:
	drive()
	_smoke.hide()

## Farları söndürüp motoru susturur.
func coast() -> void:
	_engine.hide()
	cab.hide()

func _beam(side: float) -> void:
	var at := HEADLIGHT * Vector3(side, 1, 1)
	var beam := SpotLight3D.new()
	beam.light_color = Color("fff0c4")
	beam.light_energy = 3.0
	beam.spot_range = 16.0
	beam.spot_angle = 34.0
	beam.spot_attenuation = 0.8
	beam.position = at + Vector3.BACK * BEAM_AHEAD
	beam.rotation_degrees = Vector3(-4, 180, 0)
	_engine.add_child(beam)
	var lens := MeshInstance3D.new()
	lens.mesh = _lens()
	lens.transform = Transform3D(Basis(Vector3.UP, side * SPLAY) * Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(LENS), at)
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_engine.add_child(lens)

## Yanan farın camı: bir metre yarıçaplı, +Y'ye bakan yarım küre.
static func _lens() -> Mesh:
	return Particles.keep([&"van_lens"], func() -> Mesh:
		var ball := SphereMesh.new()
		ball.is_hemisphere = true
		ball.radial_segments = 18
		ball.rings = 6
		var glow := StandardMaterial3D.new()
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.8, 1.6, 1.15)
		ball.radius = 1.0
		ball.height = 1.0
		ball.material = glow
		return ball)

func _lamp(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.position = at
	parent.add_child(lamp)
	return lamp
