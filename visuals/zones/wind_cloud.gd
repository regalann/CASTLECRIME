class_name WindCloud
extends Node3D
## Rüzgârı üfleyen bulut: korkuluğun ötesinde uyuklar gibi süzülür, esmeden önce derin bir nefes alır, sonra üfler.
## Nefesi, rüzgârın geleceğini önceden görmek içindir; rüzgârın kendisine host karar verir.

const MODEL := "res://assets/obstacles/wind_face.glb"
const EVERY := 9.0        # m, köprü boyunca iki bulut arası
const BEYOND := 1.7       # m, rüzgâr alanının dışına taşan uzaklık
const UP := 2.75          # m, altından geçilebilsin
const INHALE := 2.0       # sn, uyarı sesiyle birlikte başlar
const TIRED := 1.2        # sn, rüzgâr gelmezse nefesini bu kadar sonra bırakır
const BLOW_SPEED := 9.0   # m/sn
const MOONLIT := Color(0.40, 0.46, 0.55)  # kendi ışıltısı: gölgede kalınca gece göğüne karışmasın

## İçine çektiği hava ve üfleme gücü, 0-1.
var breath := 0.0
var blow := 0.0

var _blowing := false
var _wait := INF
var _time := 0.0
var _body: Node3D
var _cheeks: Node3D
var _mouth: Node3D
var _puffs: GPUParticles3D

## Rüzgâr alanının rüzgâr alan kenarı boyunca dizilir. `direction`: rüzgârın gittiği yön (dünya ekseninde).
static func line_up(parent: Node3D, zone: AABB, direction: Vector3) -> Array[WindCloud]:
	var way := Vector3(direction.x, 0, direction.z).normalized()
	var side := way.cross(Vector3.UP)
	var across := absf(way.x) * zone.size.x + absf(way.z) * zone.size.z
	var long := absf(side.x) * zone.size.x + absf(side.z) * zone.size.z
	var count := maxi(roundi(long / EVERY), 1)
	var out: Array[WindCloud] = []
	for i in count:
		var cloud := WindCloud.new()
		parent.add_child(cloud)
		var at := zone.get_center() - way * (across / 2.0 + BEYOND) + side * long * ((i + 1.0) / (count + 1.0) - 0.5)
		cloud.global_transform = Transform3D(Basis.looking_at(-way), Vector3(at.x, zone.position.y + UP, at.z))
		cloud._time = i * 2.3
		out.append(cloud)
	return out

func _ready() -> void:
	_body = (load(MODEL) as PackedScene).instantiate()
	add_child(_body)
	for mesh: MeshInstance3D in _body.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint: StandardMaterial3D = mesh.get_active_material(0).duplicate()
		paint.emission_enabled = true
		paint.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		paint.emission_texture = paint.albedo_texture
		paint.emission = MOONLIT
		mesh.material_override = paint
	_cheeks = _body.find_child("cheeks", true, false)
	_mouth = _body.find_child("mouth", true, false)
	_puffs = Particles.smoke(14, 0.7, 0.55, Color(0.95, 0.98, 1.0, 0.35))
	var m: ParticleProcessMaterial = _puffs.process_material
	m.direction = Vector3.BACK
	m.spread = 9.0
	m.initial_velocity_min = BLOW_SPEED * 0.7
	m.initial_velocity_max = BLOW_SPEED
	m.gravity = Vector3.ZERO
	_puffs.emitting = false
	_puffs.visibility_aabb = AABB(Vector3(-3, -3, -1), Vector3(6, 6, 9))
	_mouth.add_child(_puffs)
	EventBus.castle_cycle_changed.connect(_on_cycle)
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.HEIST:
			_calm())

func _on_cycle(tag: StringName, on: bool) -> void:
	if tag != &"wind":
		return
	_blowing = on
	_puffs.emitting = on
	if on:
		_wait = INF
	else:
		_calm()

## Rüzgâr dindi: bir sonrakinden hemen önce nefes alacak.
func _calm() -> void:
	_wait = CastleTuning.WIND_PERIOD - CastleTuning.WIND_TIME - INHALE

func _process(delta: float) -> void:
	_time += delta
	_wait -= delta
	var filling := _wait <= 0.0 and _wait > -INHALE - TIRED
	breath = move_toward(breath, 1.0 if filling else 0.0, delta / (INHALE * 0.8 if filling else 0.5))
	blow = move_toward(blow, 1.0 if _blowing else 0.0, delta / 0.25)
	var held := smoothstep(0.0, 1.0, breath) * (1.0 - blow)
	var shake := sin(_time * 34.0) * 0.012 * blow
	_body.position = Vector3(shake, sin(_time * 1.1) * 0.07, 0.30 * blow - 0.28 * held)
	_body.rotation.x = -0.14 * held + 0.10 * blow
	_body.rotation.z = sin(_time * 0.8) * 0.03
	_body.scale = Vector3.ONE * (1.0 + 0.07 * held - 0.03 * blow)
	_cheeks.scale = Vector3.ONE * (1.0 + 0.26 * held + (0.10 + 0.04 * sin(_time * 27.0)) * blow)
	_mouth.scale = Vector3.ONE * (0.70 - 0.20 * held + 0.55 * blow)
