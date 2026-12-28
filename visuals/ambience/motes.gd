class_name CastleMotes
extends GPUParticles3D
## Havada süzülen küçük şeyler: toz, tüy, konfeti... Kamerayı izler, mum ışığını yakalar.

const M := CastleTheme.Motes
const BOX := Vector3(7, 2.6, 7)
## [adet, boy (m), renk, düşme hızı, dönme, ışıldar mı]
const KINDS: Dictionary[M, Array] = {
	M.DUST: [90, 0.014, Color("ffe9c4"), 0.02, 0.0, false],
	M.FEATHERS: [36, 0.045, Color("fffaf0"), 0.16, 90.0, false],
	M.BRASS: [70, 0.016, Color("ffc860"), 0.03, 0.0, true],
	M.WISPS: [40, 0.030, Color("b9a2ff"), -0.10, 0.0, true],
	M.PETALS: [44, 0.042, Color("ff7a98"), 0.20, 120.0, false],
	M.SALT: [90, 0.013, Color("d6fff4"), 0.02, 0.0, false],
	M.FROST: [110, 0.014, Color("eaf8ff"), 0.06, 0.0, true],
	M.CONFETTI: [54, 0.036, Color("ffffff"), 0.24, 200.0, false],
	M.BUBBLES: [40, 0.036, Color("a8ff78"), -0.22, 0.0, true],
	M.EMBERS: [80, 0.016, Color("ff8a3a"), -0.18, 0.0, true],
}
const FLAT: Array[M] = [M.FEATHERS, M.PETALS, M.CONFETTI]
const CONFETTI_COLORS: Array[Color] = [Color("ff4f6d"), Color("ffd23f"), Color("3fd0ff"), Color("6ee06a"), Color("c07aff")]

func setup(theme: CastleTheme) -> void:
	var kind: Array = KINDS[theme.motes]
	amount = kind[0]
	lifetime = 9.0
	preprocess = 9.0
	local_coords = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(-BOX * 1.5, BOX * 3.0)
	if theme.motes in FLAT:
		var plane := QuadMesh.new()
		plane.size = Vector2(kind[1], kind[1] * 1.7)
		draw_pass_1 = plane
	else:
		draw_pass_1 = Particles.puff_mesh(kind[1] * 0.5)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = kind[2]
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED if kind[5] else BaseMaterial3D.SHADING_MODE_PER_VERTEX
	paint.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT_WRAP
	# Göze değecek kadar yakındaki toz bütün ekranı kaplamasın.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_OBJECT_DITHER
	paint.distance_fade_min_distance = 0.7
	paint.distance_fade_max_distance = 1.5
	material_override = paint
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = BOX
	m.gravity = Vector3.ZERO
	m.direction = Vector3.DOWN * signf(kind[3])
	m.spread = 25.0
	m.initial_velocity_min = absf(kind[3]) * 0.6
	m.initial_velocity_max = absf(kind[3])
	m.angle_min = -180.0
	m.angle_max = 180.0
	m.angular_velocity_min = -kind[4]
	m.angular_velocity_max = kind[4]
	m.particle_flag_rotate_y = theme.motes in FLAT
	m.scale_min = 0.6
	m.scale_max = 1.4
	m.scale_curve = _fade()
	m.turbulence_enabled = true
	m.turbulence_noise_strength = 0.25
	m.turbulence_noise_scale = 4.0
	m.turbulence_influence_min = 0.02
	m.turbulence_influence_max = 0.06
	if theme.motes == M.CONFETTI:
		var ramp := Gradient.new()
		ramp.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8])
		ramp.colors = PackedColorArray(CONFETTI_COLORS)
		var texture := GradientTexture1D.new()
		texture.gradient = ramp
		m.color_initial_ramp = texture
	process_material = m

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
