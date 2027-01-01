class_name CastleMotes
extends GPUParticles3D
## Havada süzülen küçük şeyler: toz, tüy, konfeti... Kamerayı izler, mum ışığını yakalar.

const M := CastleTheme.Motes
const BOX := Vector3(7, 2.6, 7)
## [adet, boy (m), renk, düşme hızı, dönme, ışıldar mı]
const KINDS: Dictionary[M, Array] = {
	M.DUST: [90, 0.014, Color("ffe9c4"), 0.02, 0.0, false],
	M.FEATHERS: [56, 0.095, Color("fffaf0"), 0.16, 90.0, false],
	M.BRASS: [70, 0.030, Color("ffc860"), 0.03, 70.0, true],
	M.WISPS: [30, 0.090, Color("b9a2ff"), -0.10, 0.0, true],
	M.PETALS: [44, 0.052, Color("ff7a98"), 0.20, 120.0, false],
	M.SALT: [90, 0.013, Color("d6fff4"), 0.02, 0.0, false],
	M.FROST: [110, 0.040, Color("eaf8ff"), 0.06, 50.0, true],
	M.CONFETTI: [54, 0.058, Color.WHITE, 0.24, 200.0, false],
	M.BUBBLES: [40, 0.044, Color("a8ff78"), -0.22, 0.0, true],
	M.EMBERS: [80, 0.016, Color("ff8a3a"), -0.18, 0.0, true],
}

## Yuvarlak tanelerin rengini boyası verir; ötekiler kendi rengini taşır.
const ROUND: Array[M] = [M.DUST, M.SALT, M.EMBERS]
## Yüzü hep kameraya dönenler; baş aşağı durmazlar.
const FACING: Array[M] = [M.BUBBLES, M.WISPS]

func setup(theme: CastleTheme) -> void:
	var kind: Array = KINDS[theme.motes]
	amount = kind[0]
	lifetime = 9.0
	preprocess = 9.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(-BOX * 1.5, BOX * 3.0)
	draw_pass_1 = shape(theme.motes)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = kind[2] if theme.motes in ROUND else Color.WHITE
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if kind[5] else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	# Göze değecek kadar yakındaki toz bütün ekranı kaplamasın.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_OBJECT_DITHER
	paint.distance_fade_min_distance = 0.7
	paint.distance_fade_max_distance = 1.5
	if theme.motes in FACING:
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		paint.billboard_keep_scale = true
		paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	material_override = paint
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = BOX
	m.gravity = Vector3.ZERO
	m.direction = Vector3.DOWN * signf(kind[3])
	m.spread = 25.0
	m.initial_velocity_min = absf(kind[3]) * 0.6
	m.initial_velocity_max = absf(kind[3])
	m.angle_max = 14.0 if theme.motes in FACING else 180.0
	m.angle_min = -m.angle_max
	m.angular_velocity_min = -kind[4]
	m.angular_velocity_max = kind[4]
	m.particle_flag_rotate_y = kind[4] > 0.0
	m.scale_min = 0.6
	m.scale_max = 1.4
	m.scale_curve = _fade()
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.25
	m.turbulence_noise_scale = 4.0
	m.turbulence_influence_min = 0.02
	m.turbulence_influence_max = 0.06
	if theme.motes == M.CONFETTI:
		m.color_initial_ramp = Particles.mixed(Particles.CONFETTI)
	process_material = m

## Türün tek tanesi.
static func shape(kind: M) -> Mesh:
	var size: float = KINDS[kind][1]
	var color: Color = KINDS[kind][2]
	match kind:
		M.FEATHERS:
			return MoteShapes.feather(size, color)
		M.PETALS:
			return MoteShapes.petal(size, color)
		M.CONFETTI:
			return MoteShapes.paper(size)
		M.BUBBLES:
			return MoteShapes.bubble(size, color)
		M.FROST:
			return MoteShapes.crystal(size, color)
		M.WISPS:
			return MoteShapes.ghost(size, color)
		M.BRASS:
			return MoteShapes.spark(size, color)
	return Particles.puff_mesh(size * 0.5)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_position = camera.global_position

func _fade() -> CurveTexture:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.0))
	curve.add_point(Vector2(0.15, 1.0))
	curve.add_point(Vector2(0.85, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	var texture := CurveTexture.new()
	texture.curve = curve
	return texture
