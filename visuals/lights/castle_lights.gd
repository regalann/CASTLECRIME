class_name CastleLights
extends Node3D
## Şatodaki LIGHT noktalarına alev ve ışık koyar. Hepsini tek yerden titretir;
## yalnızca kameraya en yakın birkaç ışık gölge düşürür.

## Bir görüntünün gölge defterine aynı anda bu kadar alev sığar.
const SHADOW_ROOM := 8
## Işığın biçimi. `offset` ışığın, `flame_at` alevin dibinin noktaya göre yeri: +Z odaya, +Y yukarı.
## Seviye masası noktayı duvardaki modelin önüne koyar; alev modelin içine geri çekilir.
const KINDS: Dictionary[StringName, Dictionary] = {
	&"torch": { "range": 9.0, "energy": 2.0, "offset": Vector3(0, 0.25, 0.25), "flame": 0.50, "flame_at": Vector3(0, -0.04, -0.08), "embers": 4 },
	&"chandelier": { "range": 16.0, "energy": 5.0, "offset": Vector3(0, -0.35, 0), "flame": 0.0, "embers": 0 },
	&"fireplace": { "range": 10.0, "energy": 3.2, "offset": Vector3(0, 0.0, 0.35), "flame": 0.75, "flame_at": Vector3(0, -0.40, -0.42), "embers": 10 },
	&"candle": { "range": 5.0, "energy": 0.9, "offset": Vector3(0, 0.15, 0), "flame": 0.0, "embers": 0, "shadow": false },
	# Kaynağı görünmez: yüksek odanın üst yarısına vuran ışık. Gölge düşürmez, gölge hakkı gerçek lambalara kalır.
	&"fill": { "range": 7.0, "energy": 1.5, "offset": Vector3.ZERO, "flame": 0.0, "embers": 0, "shadow": false },
	# Hazine odasının dev taç avizesi; mumlarını odayı süsleyen dizer.
	&"crown": { "range": 11.0, "energy": 3.0, "offset": Vector3(0, -0.9, 0), "flame": 0.0, "embers": 0, "shadow": false },
	&"lantern": { "range": 6.5, "energy": 1.3, "offset": Vector3(0, 0.1, 0.1), "flame": 0.0, "embers": 0 },
}
## Kendi ateşiyle yanan: elektrik kesilince sönmez.
const HEARTH := &"fireplace"
const SORT_INTERVAL := 0.25
## Gölge listesindeki ışık, yerini almak isteyenden bu kadar (m) uzak olmadıkça yerinde kalır.
const SHADOW_STICKINESS := 1.5
## Yürürken gölge bir anda belirip kaybolmasın: bu sürede koyulaşır, listeden çıkanınki aynı sürede solar.
const SHADOW_FADE := 0.6
## Şato sahibi ayaktayken evin ışıkları bu kat parlar.
const ALARM_BOOST := 1.35

var shadow_count := 6
## 0 sakin, 1 kovalamaca. Ortam (CastleAtmosphere) yazar.
var alarm := 0.0
## 1 yanıyor, 0 elektrik kesik: şömineden başka her ışık ve alev söner. Ortam yazar.
var power := 1.0:
	set(value):
		if (value < 0.5) != (power < 0.5):
			for sparks in _sparks:
				sparks.emitting = value >= 0.5
		power = value
		_flame.set_shader_parameter(&"power", value)
		for candles in _candles:
			if value <= 0.0 and candles.layers != 0:
				_candles[candles] = candles.layers
				candles.layers = 0
			elif value > 0.0 and candles.layers == 0:
				candles.layers = _candles[candles]
		if _wax:
			_wax.albedo_color = Color(value, value, value)
			_wax.emission_energy_multiplier = value

var _theme: CastleTheme
var _lamps: Array[OmniLight3D] = []
## Gölge düşürebilen lambalar.
var _casters: Array[OmniLight3D] = []
## Gölge listesindekiler.
var _chosen: Array[OmniLight3D] = []
var _eye: Camera3D         # filmin kamerası; yoksa oyuncununki
var _energies: PackedFloat32Array = []
var _phases: PackedFloat32Array = []
## Elektrik kesilince de yanan ışıkların sırası.
var _hearths: Dictionary[int, bool] = {}
## Avizelerin mum alevleri; sönünce geri alınacak görüntü katmanları. Boyaları ortaktır.
var _candles: Dictionary[MeshInstance3D, int] = {}
var _wax: BaseMaterial3D
## Kesintide duran kıvılcımlar.
var _sparks: Array[GPUParticles3D] = []
var _flame := ShaderMaterial.new()
var _hearth_flame := ShaderMaterial.new()
var _quad := QuadMesh.new()
var _sort_in := 0.0
var _time := 0.0

func _init() -> void:
	_flame.shader = preload("flame.gdshader")
	_hearth_flame.shader = _flame.shader
	_quad.size = Vector2.ONE
	_quad.center_offset = Vector3(0, 0.5, 0)
	_quad.material = _flame

## Gölge defterinin dört bölümünü de eşit böler. Motorun kendi ayarında büyük yer yalnız dört aleve yeter; beşincisi
## yer beğenmeyip her karede yeniden yerleşir, gölgesi de her karede baştan çizilirdi (kitaplıkta 459 bin üçgen).
static func share_shadow_room(view: Viewport) -> void:
	for quarter in 4:
		view.set_positional_shadow_atlas_quadrant_subdiv(quarter, Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4)

func use_theme(theme: CastleTheme) -> void:
	_theme = theme
	_flame.set_shader_parameter(&"tint", theme.flame)
	_hearth_flame.set_shader_parameter(&"tint", theme.flame)

func lamps() -> Array[OmniLight3D]:
	return _lamps

## `place`: alevin yeri, +Z'si odaya bakar.
func add_lamp(tag: StringName, place: Transform3D) -> void:
	var kind: Dictionary = KINDS.get(tag, KINDS[&"torch"])
	var phase := fposmod(place.origin.x * 1.7 + place.origin.z * 2.9, TAU)
	var root := Node3D.new()
	root.name = "%s%02d" % [String(tag).to_pascal_case(), _lamps.size()]
	add_child(root)
	root.global_transform = place.orthonormalized()
	var lamp := OmniLight3D.new()
	lamp.position = kind.offset
	lamp.omni_range = kind.range
	lamp.omni_attenuation = 1.1
	lamp.light_size = 0.0
	lamp.light_specular = 0.6
	lamp.shadow_bias = 0.06
	lamp.shadow_normal_bias = 1.5
	lamp.shadow_blur = 1.6
	lamp.shadow_opacity = 0.0
	lamp.shadow_caster_mask &= ~CastlePaint.OUTER_LAYER
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 45.0
	lamp.distance_fade_length = 10.0
	root.add_child(lamp)
	var hearth := tag == HEARTH
	if hearth:
		_hearths[_lamps.size()] = true
	_lamps.append(lamp)
	if kind.get("shadow", true):
		_casters.append(lamp)
	_energies.append(kind.energy)
	_phases.append(phase)
	if kind.flame > 0.0:
		var flame := MeshInstance3D.new()
		flame.mesh = _quad
		if hearth:
			flame.material_override = _hearth_flame
		flame.position = kind.flame_at
		flame.scale = Vector3.ONE * float(kind.flame)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(flame)
	if kind.embers > 0:
		var sparks := _embers(kind.embers, kind.flame)
		sparks.position += kind.flame_at
		root.add_child(sparks)
		if not hearth:
			_sparks.append(sparks)
			sparks.emitting = power >= 0.5
	_sort_in = 0.0

## Kendi ışığı olmayan küçük alevler, dipleri `spots` noktalarında (dünya).
func add_flames(spots: Array[Vector3], size: float) -> void:
	var places: Array[Transform3D] = []
	for spot in spots:
		places.append(Transform3D(Basis.from_scale(Vector3.ONE * size), spot))
	var node := LowPoly.many(_quad, places)
	node.material_override = _flame
	node.top_level = true
	add_child(node)

## Avizenin ve yerdeki şamdanın modelindeki mum alevleri: ışıklarıyla birlikte sönerler.
func add_candles(candles: MeshInstance3D) -> void:
	if _wax == null:
		_wax = candles.get_active_material(0).duplicate() as BaseMaterial3D
	candles.material_override = _wax
	_candles[candles] = candles.layers

func _process(delta: float) -> void:
	if _theme == null:
		return
	_time += delta
	_flame.set_shader_parameter(&"alarm", alarm)
	_hearth_flame.set_shader_parameter(&"alarm", alarm)
	var color := _theme.flame.lerp(_theme.alarm, alarm * 0.55)
	var base := _theme.flame_energy * lerpf(1.0, ALARM_BOOST, alarm)
	for i in _lamps.size():
		var t := _time * lerpf(1.0, 1.8, alarm)
		var flicker := 1.0 + sin(t * 7.3 + _phases[i]) * 0.045 + sin(t * 13.1 + _phases[i] * 2.3) * 0.035 + sin(t * 2.1 + _phases[i]) * 0.04
		_lamps[i].light_energy = _energies[i] * base * flicker * (1.0 if i in _hearths else power)
		_lamps[i].light_color = color
	_sort_in -= delta
	if _sort_in <= 0.0:
		_sort_in = SORT_INTERVAL
		_choose_shadows()
	_fade_shadows(delta)

## Görüntü başka bir kameraya kesilince oranın gölgeleri hemen yerinde olur. `null`: yine oyuncunun gözü.
func cut_to(camera: Camera3D) -> void:
	_eye = camera
	_choose_shadows()
	_fade_shadows(SHADOW_FADE)

func _choose_shadows() -> void:
	var camera := _eye if _eye else get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var order: Array[OmniLight3D] = _casters.duplicate()
	order.sort_custom(func(a: OmniLight3D, b: OmniLight3D) -> bool: return _shadow_rank(a, eye) < _shadow_rank(b, eye))
	_chosen = order.slice(0, shadow_count)

func _shadow_rank(lamp: OmniLight3D, eye: Vector3) -> float:
	return lamp.global_position.distance_to(eye) - (SHADOW_STICKINESS if lamp in _chosen else 0.0)

## Defterde yer kalmadıysa yeni seçilen alev, bırakılanlardan birinin gölgesi silinene kadar bekler.
func _fade_shadows(delta: float) -> void:
	var room := SHADOW_ROOM - 1   # biri sahibin fenerinindir
	for lamp in _casters:
		if lamp.shadow_opacity > 0.0:
			if lamp not in _chosen:
				_darken(lamp, 0.0, delta)
			room -= int(lamp.shadow_opacity > 0.0)
	for lamp in _chosen:
		if lamp.shadow_opacity > 0.0 or room > 0:
			room -= int(lamp.shadow_opacity == 0.0)
			_darken(lamp, 1.0, delta)

func _darken(lamp: OmniLight3D, goal: float, delta: float) -> void:
	if lamp.shadow_opacity == goal:
		return
	lamp.shadow_opacity = move_toward(lamp.shadow_opacity, goal, delta / SHADOW_FADE)
	# Aynı değeri yeniden yazmak bile gölgeyi baştan çizdirir.
	if lamp.shadow_enabled != (lamp.shadow_opacity > 0.0):
		lamp.shadow_enabled = lamp.shadow_opacity > 0.0

func _embers(amount: int, width: float) -> GPUParticles3D:
	var p := Particles.make(amount, 1.4, Particles.box_mesh(0.018), Color(1.0, 0.62, 0.25))
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.12 * width
	m.direction = Vector3.UP
	m.spread = 22.0
	m.initial_velocity_min = 0.35
	m.initial_velocity_max = 0.8
	m.gravity = Vector3(0, 0.35, 0)
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.6
	m.turbulence_noise_scale = 3.0
	p.position.y = 0.25 * width
	p.visibility_range_end = 18.0
	return p
