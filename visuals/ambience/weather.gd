class_name CastleWeather
extends GPUParticles3D
## Açık alana (avlu) yağan hava. Şatonun içine girmez: yalnızca verilen kutunun üstünden bırakılır
## ve yere varınca söner. Kutu dünya konumundadır, tabanı yerdir.

const W := CastleTheme.Weather
const TOP := 14.0          # m; 7 metrelik devin gözü de bunun altındadır
const DENSITY_TOP := 9.0   # m, yoğunluk sayılarının yazıldığı yükseklik
const AMOUNT_MAX := 3200
## [m² başına adet, hız (m/sn), renk, en x boy (m), savrulma (derece)]
const KINDS: Dictionary[W, Array] = {
	W.DRIZZLE: [1.5, 11.0, Color(0.72, 0.84, 1.0, 0.34), Vector2(0.010, 0.30), 3.0],
	W.SNOW: [4.0, 1.1, Color(1, 1, 1, 0.95), Vector2(0.085, 0.085), 22.0],
	W.MIST: [0.06, 0.25, Color(1, 1, 1, 0.055), Vector2(3.2, 1.6), 14.0],   # rengi aydan
	W.EMBERS: [0.8, -0.9, Color(1.0, 0.48, 0.16, 1.0), Vector2(0.050, 0.050), 28.0],
}

func setup(theme: CastleTheme, area: AABB) -> void:
	var kind: Array = KINDS[theme.weather]
	var speed: float = kind[1]
	var rising := speed < 0.0
	var depth := 1.0 if theme.weather == W.MIST else TOP / DENSITY_TOP
	amount = clampi(roundi(area.size.x * area.size.z * float(kind[0]) * depth), 8, AMOUNT_MAX)
	lifetime = TOP / absf(speed) if theme.weather != W.MIST else 14.0
	preprocess = lifetime
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = kind[3]
	draw_pass_1 = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = kind[2] * (Color.WHITE.lerp(theme.moonlight, 0.6) if theme.weather == W.MIST else Color.WHITE)
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	if theme.weather == W.DRIZZLE:
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	else:
		paint.albedo_texture = Particles.soft_dot()
	# Kameraya yapışan tane ekranı kaplamasın.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 0.4
	paint.distance_fade_max_distance = 1.6
	if theme.weather == W.MIST:
		paint.proximity_fade_enabled = true
		paint.proximity_fade_distance = 1.2
	material_override = paint
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var thickness := 0.5 if theme.weather != W.MIST else 0.7
	m.emission_box_extents = Vector3(area.size.x / 2.0, thickness, area.size.z / 2.0)
	m.gravity = Vector3.ZERO
	m.direction = Vector3.UP if rising else Vector3.DOWN
	m.spread = kind[4]
	m.initial_velocity_min = absf(speed) * 0.85
	m.initial_velocity_max = absf(speed)
	m.scale_min = 0.6
	m.scale_max = 1.3
	if theme.weather == W.MIST:
		m.direction = Vector3.RIGHT
		m.color_ramp = Particles.ramp([0.0, 0.3, 0.7, 1.0], [Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	process_material = m
	var floor_center := Vector3(area.get_center().x, area.position.y, area.get_center().z)
	var low := rising or theme.weather == W.MIST
	global_position = floor_center + Vector3.UP * (0.6 if low else TOP)
	visibility_aabb = AABB(Vector3(-area.size.x / 2.0 - 2.0, -TOP - 1.0, -area.size.z / 2.0 - 2.0), Vector3(area.size.x + 4.0, TOP * 2.0 + 2.0, area.size.z + 4.0))
