class_name CastleWeather
extends GPUParticles3D
## Açık alana (avlu) yağan hava. Şatonun içine girmez: yalnızca verilen kutunun üstünden bırakılır
## ve yere varınca söner. Kutu dünya konumundadır, tabanı yerdir.

const W := CastleTheme.Weather
const TOP := 9.0
const AMOUNT_MAX := 2000
## [m² başına adet, hız (m/sn), renk, en x boy (m), savrulma, ışıldar mı]
const KINDS: Dictionary[W, Array] = {
	W.DRIZZLE: [0.9, 11.0, Color(0.72, 0.84, 1.0, 0.34), Vector2(0.010, 0.30), 0.0, true],
	W.SNOW: [4.0, 1.1, Color(1, 1, 1, 0.95), Vector2(0.060, 0.060), 0.35, true],
	W.SEA_MIST: [0.05, 0.25, Color(0.75, 1.0, 0.95, 0.045), Vector2(3.2, 1.6), 0.2, true],
	W.EMBERS: [0.25, -0.9, Color(1.0, 0.48, 0.16, 1.0), Vector2(0.030, 0.030), 0.6, true],
}

func setup(theme: CastleTheme, area: AABB) -> void:
	var kind: Array = KINDS[theme.weather]
	var speed: float = kind[1]
	var rising := speed < 0.0
	amount = clampi(roundi(area.size.x * area.size.z * float(kind[0])), 8, AMOUNT_MAX)
	lifetime = TOP / absf(speed) if theme.weather != W.SEA_MIST else 14.0
	preprocess = lifetime
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = kind[3]
	draw_pass_1 = quad
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = kind[2]
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	if theme.weather == W.DRIZZLE:
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	else:
		paint.albedo_texture = _soft_dot()
	if theme.weather == W.SEA_MIST:
		paint.proximity_fade_enabled = true
		paint.proximity_fade_distance = 1.2
	material_override = paint
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	var thickness := 0.5 if theme.weather != W.SEA_MIST else 0.7
	m.emission_box_extents = Vector3(area.size.x / 2.0, thickness, area.size.z / 2.0)
	m.gravity = Vector3.ZERO
	m.direction = Vector3.UP if rising else Vector3.DOWN
	m.spread = 3.0 if theme.weather == W.DRIZZLE else 14.0
	m.initial_velocity_min = absf(speed) * 0.85
	m.initial_velocity_max = absf(speed)
	m.scale_min = 0.6
	m.scale_max = 1.3
	if kind[4] > 0.0:
		m.turbulence_enabled = true
		m.turbulence_noise_strength = kind[4]
		m.turbulence_noise_scale = 5.0
		m.turbulence_influence_min = 0.02
		m.turbulence_influence_max = 0.08
	if theme.weather == W.SEA_MIST:
		m.direction = Vector3.RIGHT
		m.color_ramp = _breathe()
	process_material = m
	var floor_center := Vector3(area.get_center().x, area.position.y, area.get_center().z)
	var low := rising or theme.weather == W.SEA_MIST
	global_position = floor_center + Vector3.UP * (0.6 if low else TOP)
	visibility_aabb = AABB(Vector3(-area.size.x / 2.0 - 2.0, -TOP - 1.0, -area.size.z / 2.0 - 2.0), Vector3(area.size.x + 4.0, TOP * 2.0 + 2.0, area.size.z + 4.0))

static func _soft_dot() -> GradientTexture2D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.65), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = ramp
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	return texture

static func _breathe() -> GradientTexture1D:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var texture := GradientTexture1D.new()
	texture.gradient = ramp
	return texture
