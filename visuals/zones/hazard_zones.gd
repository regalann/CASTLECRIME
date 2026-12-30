class_name HazardZones
extends Node3D
## Alanı veya zamanı olan engellerin görüntüsü: sis, su, rüzgâr, altın zemin, çan ve horultu halkaları.
## Engel noktalarını `level_hazard` grubundan alır; dönemleri `castle_cycle_changed`, sisi `obstacle_state_changed` verir.

const GROUP := &"level_hazard"
## Sis engelinin durumu: 0 dolu, başka her değer dağıtılmış.
const FOG_FULL := 0
const FOG_FADE := 2.5        # sn
const FOG_SOFT := 1.0        # m, sisin yanları bu payda dağılır; oyundaki sınır ortasındadır
const PULSE_PERIOD := 0.9    # sn, çan çalarken iki halka arası
const PULSE_SIZE := 6.0      # m
const PULSES: Dictionary[StringName, Color] = {
	&"clock_gong": Color(1.0, 0.80, 0.32, 0.8), &"dragon": Color(1.0, 0.45, 0.20, 0.6),
}

var waters: Array[TideWater] = []
var winds: Array[WindGusts] = []
var clouds: Array[WindCloud] = []
## Engel kimliği -> sis kutusu.
var fogs: Dictionary[int, MeshInstance3D] = {}
var masks: FogMasks

var _pulsing: Dictionary[StringName, bool] = {}
var _sources: Dictionary[StringName, Array] = {}
var _next_pulse := 0.0

func _ready() -> void:
	EventBus.castle_cycle_changed.connect(_on_cycle)
	EventBus.obstacle_state_changed.connect(_on_obstacle_state)

func build(hazards: Array[Marker3D], theme: CastleTheme, castle_transform := Transform3D.IDENTITY) -> void:
	for m in hazards:
		var tag: StringName = m.get(&"tag")
		var zone: AABB = castle_transform * (m.get(&"zone") as AABB)
		if PULSES.has(tag):
			_sources.get_or_add(tag, []).append(m.global_position)
		if tag == &"glass":
			CaseFrame.stand(self, m, theme.id == &"ice_castle")
		if not zone.has_volume():
			continue
		match tag:
			&"tide":
				var water := TideWater.new()
				add_child(water)
				water.setup(zone, theme)
				waters.append(water)
			&"wind":
				var wind := WindGusts.new()
				add_child(wind)
				wind.setup(zone, m.global_basis.z)
				winds.append(wind)
				clouds.append_array(WindCloud.line_up(self, zone, m.global_basis.z))
			&"fog":
				fogs[m.get(&"id")] = _fog(zone)
				if masks == null:
					masks = FogMasks.new()
					add_child(masks)
			&"gold_floor":
				add_child(_glitter(zone))
				add_child(GoldFloor.spread(zone, theme))

func is_submerged(point: Vector3) -> bool:
	return surface_over(point) > -INF

## Noktanın üstündeki suyun yüzeyi; nokta su altında değilse -INF.
func surface_over(point: Vector3) -> float:
	for water in waters:
		if water.covers(point):
			return water.global_position.y
	return -INF

## Mahzeni basan suyun yerden yüksekliği (m), kuruyken 0.
func tide_height() -> float:
	return waters.reduce(func(most: float, water: TideWater) -> float: return maxf(most, water.height()), 0.0)

func _on_cycle(tag: StringName, on: bool) -> void:
	match tag:
		&"tide":
			for water in waters:
				water.rising = on
		&"wind":
			for wind in winds:
				wind.blowing = on
	if PULSES.has(tag):
		_pulsing[tag] = on
		_next_pulse = 0.0

func _on_obstacle_state(obstacle_id: int, tag: StringName, state: int) -> void:
	if tag == &"fog" and fogs.has(obstacle_id):
		var fog := fogs[obstacle_id]
		fog.create_tween().tween_property(fog, ^"material_override:shader_parameter/amount", 1.0 if state == FOG_FULL else 0.0, FOG_FADE)

func _process(delta: float) -> void:
	_next_pulse -= delta
	if _next_pulse > 0.0:
		return
	_next_pulse = PULSE_PERIOD
	for tag: StringName in _pulsing:
		if _pulsing[tag]:
			for at: Vector3 in _sources.get(tag, []):
				_pulse(at, PULSES[tag])

## Çandan yayılan, kameraya dönük halka.
func _pulse(at: Vector3, color: Color) -> void:
	var ring := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://visuals/effects/ring.gdshader")
	quad.material = paint
	ring.mesh = quad
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.set_instance_shader_parameter(&"tint", color)
	add_child(ring)
	ring.global_position = at
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_to(at) > 0.1:
		ring.global_basis = camera.global_basis
	ring.scale = Vector3.ONE * PULSE_SIZE
	var tween := ring.create_tween()
	tween.tween_method(func(age: float) -> void: ring.set_instance_shader_parameter(&"age", age), 0.0, 1.0, PULSE_PERIOD * 1.6)
	tween.tween_callback(ring.queue_free)

func _fog(zone: AABB) -> MeshInstance3D:
	var size := Vector3(zone.size.x + FOG_SOFT, CastleTuning.FOG_TOP, zone.size.z + FOG_SOFT)
	var box := BoxMesh.new()
	box.size = size
	var paint := ShaderMaterial.new()
	paint.shader = preload("fog_box.gdshader")
	paint.set_shader_parameter(&"half_size", size / 2.0)
	paint.set_shader_parameter(&"soft", FOG_SOFT)
	paint.set_shader_parameter(&"amount", 1.0)
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = Vector3(zone.get_center().x, zone.position.y + size.y / 2.0, zone.get_center().z)
	return node

## Altın zeminde rastgele çakan yıldızlar.
func _glitter(zone: AABB) -> GPUParticles3D:
	var p := Particles.make(clampi(roundi(zone.size.x * zone.size.z * 1.2), 8, 120), 0.9, Particles.star_mesh(0.09), Color("ffe27a"))
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(zone.size.x / 2.0, 0.02, zone.size.z / 2.0)
	m.gravity = Vector3.ZERO
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	p.position = Vector3(zone.get_center().x, zone.position.y + 0.1, zone.get_center().z)
	p.visibility_aabb = AABB(-zone.size, zone.size * 2.0)
	return p
