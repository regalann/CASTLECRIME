class_name CastleAtmosphere
extends Node3D
## Günün şatosunun gökyüzü, ay ışığı, alevleri, havası ve rengi. Sahnede bir tane olur, menüde de çalışır.
## `EventBus.castle_ready` gelince sahnedeki şatoyu kendisi bulup giydirir. Başka yerde `dress(şato, gün)` çağrılır.

enum Quality { LOW, MEDIUM, HIGH }

## Ay güneydoğudadır: avluyu, cepheyi ve doğu ile güney pencerelerini aydınlatır.
const MOON_ANGLES := Vector3(-38, 40, 0)
const SHADOWS: Dictionary[Quality, int] = { Quality.LOW: 1, Quality.MEDIUM: 5, Quality.HIGH: 9 }
const MSAA: Dictionary[Quality, Viewport.MSAA] = {
	Quality.LOW: Viewport.MSAA_DISABLED, Quality.MEDIUM: Viewport.MSAA_2X, Quality.HIGH: Viewport.MSAA_4X,
}
## Sahibin durumuna göre evin telaşı.
const ALARM: Dictionary[EventBus.OwnerState, float] = {
	EventBus.OwnerState.SLEEPING: 0.0,
	EventBus.OwnerState.RETURNING: 0.35,
	EventBus.OwnerState.SEARCHING: 0.7,
	EventBus.OwnerState.CHASING: 1.0,
}
const ALARM_SPEED := 0.6   # /sn
const UNDERWATER_FOG := 0.22
const UNDERWATER_COLOR := Color("1c6a70")
## Seviye masasının ışık noktaları (LevelMarker, `tag`: torch, chandelier, fireplace).
const LIGHT_GROUP := &"level_light"

@export var quality := Quality.MEDIUM:
	set(value):
		quality = value
		_apply_quality()

var theme: CastleTheme
var environment := Environment.new()
var moon := DirectionalLight3D.new()
var lights: CastleLights
var zones: HazardZones

var _under_water := false
var _alarm := 0.0
var _alarm_target := 0.0
## Şatoya bağlı olan her şey; şato değişince birlikte silinir.
var _dressing: Node3D

func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	moon.rotation_degrees = MOON_ANGLES
	add_child(moon)
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: undress())
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void: _alarm_target = ALARM[state])
	if theme == null:
		use_theme(CastleThemes.for_day(1))

func _on_castle_ready(day: int) -> void:
	var castle := find_castle()
	if castle:
		dress(castle, day)

## Yeni günde şato baştan kurulur; eskisinin ışıkları boşlukta asılı kalmasın.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase == EventBus.Phase.LOBBY:
		undress()

## Sahnedeki şato. Doğma noktaları her şatoda vardır, onlardan yukarı çıkılır.
func find_castle() -> Level:
	var node := get_tree().get_first_node_in_group(LevelMarker.GROUPS[LevelMarker.Kind.PLAYER_SPAWN])
	while node and node is not Level:
		node = node.get_parent()
	return node

func undress() -> void:
	if _dressing:
		_dressing.queue_free()
	_dressing = null
	lights = null
	zones = null
	_alarm = 0.0
	_alarm_target = 0.0

## Kurulmuş şatoyu giydirir. Yeniden çağrılınca eskisini siler.
func dress(castle: Level, day: int) -> void:
	var open_areas: Array[AABB] = []
	var pits: Array[Rect2] = []
	var bounds := AABB()
	for r in castle.layout.rooms:
		var room := castle.global_transform * AABB(Vector3(r.rect.position.x, _floor_of(r), r.rect.position.y), Vector3(r.rect.size.x, 4, r.rect.size.y))
		bounds = room if bounds.size == Vector3.ZERO else bounds.merge(room)
		if r.open_sky:
			open_areas.append(room)
		if _floor_of(r) < 0.0:
			pits.append(Rect2(room.position.x, room.position.z, room.size.x, room.size.z))
	var lamps: Array[Marker3D] = []
	lamps.assign(get_tree().get_nodes_in_group(LIGHT_GROUP).filter(castle.is_ancestor_of))
	dress_with(castle, day, lamps, open_areas)
	add_surroundings(bounds, pits)
	var hazards: Array[Marker3D] = []
	hazards.assign(get_tree().get_nodes_in_group(HazardZones.GROUP).filter(castle.is_ancestor_of))
	add_hazards(hazards, castle.global_transform)
	# Işık noktası olmayan şato karanlık kalmasın.
	if lamps.is_empty():
		for r in castle.layout.rooms:
			if not r.open_sky:
				var center := r.rect.get_center()
				lights.add_lamp(&"chandelier", castle.global_transform * Transform3D(Basis.IDENTITY, Vector3(center.x, _floor_of(r) + minf(r.height - 0.6, 4.4), center.y)))

## Katları olmayan eski planlarda her oda yerdedir.
static func _floor_of(room: LevelLayout.Room) -> float:
	return room.call(&"floor_y") if room.has_method(&"floor_y") else 0.0

## Level olmayan sahneler için: ışık noktalarının `tag` alanı ve gökyüzüne açık kutular doğrudan verilir.
func dress_with(castle: Node3D, day: int, lamps: Array[Marker3D], open_areas: Array[AABB]) -> void:
	undress()
	use_theme(CastleThemes.for_day(day))
	_dressing = Node3D.new()
	_dressing.name = "Dressing"
	add_child(_dressing)
	lights = CastleLights.new()
	lights.use_theme(theme)
	_dressing.add_child(lights)
	for m in lamps:
		lights.add_lamp(m.get(&"tag"), m.global_transform)
	CastlePaint.apply(castle, theme)
	var roof := CastlePaint.roof(castle)
	if roof:
		_dressing.add_child(roof)
	var motes := CastleMotes.new()
	motes.setup(theme)
	_dressing.add_child(motes)
	if theme.weather != CastleTheme.Weather.CLEAR:
		for area in open_areas:
			var weather := CastleWeather.new()
			_dressing.add_child(weather)
			weather.setup(theme, area)
	_apply_quality()

func add_surroundings(bounds: AABB, pits: Array[Rect2] = []) -> void:
	var outside := CastleSurroundings.new()
	_dressing.add_child(outside)
	outside.setup(theme, bounds, pits)

func add_hazards(hazards: Array[Marker3D], castle_transform := Transform3D.IDENTITY) -> void:
	zones = HazardZones.new()
	_dressing.add_child(zones)
	zones.build(hazards, theme, castle_transform)

func use_theme(value: CastleTheme) -> void:
	theme = value
	_paint_sky()
	_paint_air()
	_apply_quality()

func _paint_sky() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("sky/night_sky.gdshader")
	paint.set_shader_parameter(&"top_color", theme.sky_top)
	paint.set_shader_parameter(&"horizon_color", theme.sky_horizon)
	paint.set_shader_parameter(&"hills_color", theme.hills)
	paint.set_shader_parameter(&"moon_color", theme.moon)
	paint.set_shader_parameter(&"clouds", theme.clouds)
	paint.set_shader_parameter(&"stars", theme.stars)
	paint.set_shader_parameter(&"aurora", theme.aurora)
	paint.set_shader_parameter(&"aurora_color", theme.aurora_color)
	var sky := Sky.new()
	sky.sky_material = paint
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	moon.light_color = theme.moonlight
	moon.light_energy = theme.moonlight_energy
	moon.light_angular_distance = 0.0
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.directional_shadow_max_distance = 60.0

func _paint_air() -> void:
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = theme.ambient
	environment.ambient_light_energy = theme.ambient_energy
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	environment.tonemap_exposure = 1.15
	_under_water = false
	environment.fog_enabled = true
	environment.fog_light_color = theme.fog
	environment.fog_density = theme.fog_density
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.adjustment_saturation = theme.saturation
	environment.adjustment_contrast = theme.contrast
	environment.glow_intensity = 0.6
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.2
	environment.ssao_light_affect = 0.15
	environment.volumetric_fog_density = theme.fog_density * 1.6
	environment.volumetric_fog_albedo = theme.fog.lerp(Color.WHITE, 0.6)
	environment.volumetric_fog_length = 40.0
	environment.volumetric_fog_ambient_inject = 0.2

func _apply_quality() -> void:
	environment.glow_enabled = quality != Quality.LOW
	environment.ssao_enabled = quality != Quality.LOW
	environment.volumetric_fog_enabled = quality == Quality.HIGH
	if is_inside_tree():
		get_viewport().msaa_3d = MSAA[quality]
	if lights:
		lights.shadow_count = SHADOWS[quality]

## Başı suyun altında kalan oyuncu bulanık görür.
func _update_water_view() -> void:
	var camera := get_viewport().get_camera_3d()
	var under := zones != null and camera != null and zones.is_submerged(camera.global_position)
	if under == _under_water:
		return
	_under_water = under
	environment.fog_density = UNDERWATER_FOG if under else theme.fog_density
	environment.fog_light_color = UNDERWATER_COLOR if under else theme.fog

func _process(delta: float) -> void:
	_update_water_view()
	if _alarm == _alarm_target:
		return
	_alarm = move_toward(_alarm, _alarm_target, delta * ALARM_SPEED)
	if lights:
		lights.alarm = _alarm
	environment.ambient_light_energy = theme.ambient_energy * lerpf(1.0, 1.25, _alarm)
