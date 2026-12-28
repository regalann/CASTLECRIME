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
## Ay gölgesinin kademesi ve uzaklığı (m). Ay gölgesi her karede yeniden çizilir, en pahalı iş odur.
const MOON_SPLITS: Dictionary[Quality, DirectionalLight3D.ShadowMode] = {
	Quality.LOW: DirectionalLight3D.SHADOW_ORTHOGONAL, Quality.MEDIUM: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, Quality.HIGH: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
}
const MOON_REACH: Dictionary[Quality, float] = { Quality.LOW: 28.0, Quality.MEDIUM: 45.0, Quality.HIGH: 60.0 }
## Üç boyutlu görüntünün ekrana oranı; arayüz hep tam çözünürlüktedir.
const SHARPNESS: Dictionary[Quality, float] = { Quality.LOW: 0.75, Quality.MEDIUM: 1.0, Quality.HIGH: 1.0 }
const GROUP := &"castle_atmosphere"
## Bundan yüksek oda iki katlıdır: meşaleler üst yarısına yetmez, tavana yakın dolgu ışığı konur.
const TALL_ROOM := 5.0     # m
const FILL_EVERY := 8.0    # m, dolgu ışıklarının aralığı
const FILL_BELOW_CEILING := 1.7
const ALARM_SPEED := 0.6   # /sn
const UNDERWATER_FOG := 0.22
const UNDERWATER_COLOR := Color("1c6a70")
## Seviye masasının ışık noktaları (LevelMarker, `tag`: torch, chandelier, fireplace).
const LIGHT_GROUP := &"level_light"

@export var quality := Quality.MEDIUM:
	set(value):
		quality = value
		_frames.restart()
		_apply_quality()
## Açıkken kalite ekran kartına göre başlar, oyun yavaşlarsa bir kademe iner. Oyuncu seçince kapanır.
@export var auto_quality := true

var theme: CastleTheme
var environment := Environment.new()
var moon := DirectionalLight3D.new()
var lights: CastleLights
var zones: HazardZones

var _under_water := false
var _frames := FrameWatch.new()
var _alarm := 0.0
var _alarm_target := 0.0
## Şatoya bağlı olan her şey; şato değişince birlikte silinir.
var _dressing: Node3D

func _ready() -> void:
	add_to_group(GROUP)
	if auto_quality:
		quality = quality_for(RenderingServer.get_video_adapter_type())
	get_viewport().use_occlusion_culling = true
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	moon.rotation_degrees = MOON_ANGLES
	moon.light_cull_mask &= ~CastlePaint.CEILING_LAYER
	add_child(moon)
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: undress())
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void: _alarm_target = ALARM[state])
	if theme == null:
		use_theme(CastleThemes.for_day(1))

## Ayar ekranı bunu çağırır.
func choose_quality(value: Quality) -> void:
	auto_quality = false
	quality = value

static func quality_for(adapter: RenderingDevice.DeviceType) -> Quality:
	if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return Quality.LOW
	return Quality.MEDIUM

func _on_castle_ready(day: int) -> void:
	var castle := find_castle()
	if castle:
		dress(castle, day)
		_paint_doors.call_deferred()

## Kapıları etkileşim masası aynı sinyalde kurar; o bitince boyanırlar.
func _paint_doors() -> void:
	for door in get_tree().root.find_children("*", "Door", true, false):
		CastlePaint.apply(door, theme)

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

## Kurulmuş şatoyu giydirir. Yeniden çağrılınca eskisini siler; şato sahneden kalkınca süsleri de kalkar.
func dress(castle: Level, day: int) -> void:
	if not castle.tree_exiting.is_connected(undress):
		castle.tree_exiting.connect(undress)
	var open_areas: Array[AABB] = []
	var pits: Array[Rect2] = []
	var bounds := AABB()
	for r in castle.layout.rooms:
		var room := castle.global_transform * AABB(Vector3(r.rect.position.x, r.floor_y(), r.rect.position.y), Vector3(r.rect.size.x, 4, r.rect.size.y))
		bounds = room if bounds.size == Vector3.ZERO else bounds.merge(room)
		if r.open_sky:
			open_areas.append(room)
		if r.floor_y() < 0.0:
			pits.append(Rect2(room.position.x, room.position.z, room.size.x, room.size.z))
	var lamps: Array[Marker3D] = []
	var switched := _switched_lights(castle)
	lamps.assign(get_tree().get_nodes_in_group(LIGHT_GROUP).filter(func(m: Node) -> bool:
		return castle.is_ancestor_of(m) and m.get(&"id") not in switched))
	dress_with(castle, day, lamps, open_areas)
	add_surroundings(bounds, pits)
	var hazards: Array[Marker3D] = []
	hazards.assign(get_tree().get_nodes_in_group(HazardZones.GROUP).filter(castle.is_ancestor_of))
	add_hazards(hazards, castle.global_transform)
	_furnish(castle)
	var lamp_spots: Array[Vector3] = []
	for m in lamps:
		lamp_spots.append(castle.to_local(m.global_position))
	for spot in fill_spots(castle.layout.rooms, lamp_spots):
		lights.add_lamp(&"fill", castle.global_transform * Transform3D(Basis.IDENTITY, spot))
	# Işık noktası olmayan şato karanlık kalmasın.
	if lamps.is_empty():
		for r in castle.layout.rooms:
			if not r.open_sky:
				var center := r.rect.get_center()
				lights.add_lamp(&"chandelier", castle.global_transform * Transform3D(Basis.IDENTITY, Vector3(center.x, r.floor_y() + minf(r.height - 0.6, 4.4), center.y)))

## Şatonun planına bakarak eklenenler: altı boş duvarların kirişi, pencerelerden süzülen ay, duvarlardaki flamalar,
## kımıldayan süsler.
func _furnish(castle: Level) -> void:
	var ledges := CastleLedges.new()
	_dressing.add_child(ledges)
	ledges.global_transform = castle.global_transform
	ledges.setup(castle.layout, theme)
	var shafts := MoonShafts.new()
	_dressing.add_child(shafts)
	shafts.global_transform = castle.global_transform
	shafts.setup(castle.layout, theme, -moon.global_basis.z * castle.global_basis)
	var hangings := WallHangings.new()
	_dressing.add_child(hangings)
	hangings.global_transform = castle.global_transform
	hangings.setup(castle.layout, theme)
	var pieces := LivingPieces.new()
	_dressing.add_child(pieces)
	pieces.setup(castle, lights)

## Yüksek odaların üst yarısını aydınlatacak noktalar. `lamps`: ışık noktalarının yerleri; hepsi şatonun
## kendi konumundadır. Tepesinde zaten avize olan yer atlanır.
static func fill_spots(rooms: Array[LevelLayout.Room], lamps: Array[Vector3]) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for r in rooms:
		if r.open_sky or r.height < TALL_ROOM:
			continue
		var count := Vector2i((r.rect.size / FILL_EVERY).ceil())
		for x in count.x:
			for z in count.y:
				var at := r.rect.position + r.rect.size * Vector2(x + 0.5, z + 0.5) / Vector2(count)
				var spot := Vector3(at.x, r.floor_y() + r.height - FILL_BELOW_CEILING, at.y)
				var lit := false
				for lamp in lamps:
					if lamp.y > r.floor_y() + TALL_ROOM - 1.0 and Vector2(lamp.x - spot.x, lamp.z - spot.z).length() < FILL_EVERY / 2.0:
						lit = true
				if not lit:
					spots.append(spot)
	return spots

## Kolla yakılan avizelerin numaraları. Onlar sönük başlar, ışıklarını etkileşim masası açar.
func _switched_lights(castle: Level) -> Array[int]:
	var ids: Array[int] = []
	for lever in castle.markers(LevelMarker.Kind.SWITCH):
		if lever.settings.has("light"):
			ids.append(lever.settings["light"])
	return ids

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
		if m.get(&"tag") == &"torch":
			_drop_shadow(m.get(&"model"))
	CastlePaint.apply(castle, theme)
	var roof := CastlePaint.roof(castle)
	if roof:
		_dressing.add_child(roof)
	var occluders := CastleOccluders.build(castle)
	if occluders:
		_dressing.add_child(occluders)
	var motes := CastleMotes.new()
	motes.setup(theme)
	_dressing.add_child(motes)
	if theme.weather != CastleTheme.Weather.CLEAR:
		for area in open_areas:
			var weather := CastleWeather.new()
			_dressing.add_child(weather)
			weather.setup(theme, area)
	_apply_quality()

## Alev meşalenin hemen önündedir: kendi kolunun gölgesi duvara dev bir pençe gibi düşerdi.
func _drop_shadow(torch: Node3D) -> void:
	if torch:
		for mesh: MeshInstance3D in torch.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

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
		get_viewport().scaling_3d_scale = SHARPNESS[quality]
	moon.directional_shadow_mode = MOON_SPLITS[quality]
	moon.directional_shadow_max_distance = MOON_REACH[quality]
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
	if auto_quality and _dressing and quality > Quality.LOW and _frames.is_slow(delta):
		quality = (quality - 1) as Quality
	if _alarm == _alarm_target:
		return
	_alarm = move_toward(_alarm, _alarm_target, delta * ALARM_SPEED)
	if lights:
		lights.alarm = _alarm
	environment.ambient_light_energy = theme.ambient_energy * lerpf(1.0, 1.25, _alarm)
