class_name WindGusts
extends GPUParticles3D
## Köprüyü süpüren rüzgârın çizgileri. Esmeden önce de tek tük geçer ki oyuncu yönünü görsün.

const IDLE := 0.06
const SPEED := 13.0

var blowing := false

## `direction`: rüzgârın gittiği yön (dünya ekseninde).
func setup(zone: AABB, direction: Vector3) -> void:
	var flat := Vector3(direction.x, 0, direction.z).normalized()
	var across := absf(flat.x) * zone.size.x + absf(flat.z) * zone.size.z
	amount = clampi(roundi(zone.get_volume() * 0.35), 24, 260)
	amount_ratio = IDLE
	lifetime = maxf((across + 4.0) / SPEED, 0.4)
	draw_pass_1 = BoxMesh.new()
	(draw_pass_1 as BoxMesh).size = Vector3(0.018, 1.1, 0.018)
	material_override = Particles.glow(Color(0.90, 0.97, 1.0, 0.42))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	transform_align = GPUParticles3D.TRANSFORM_ALIGN_Y_TO_VELOCITY
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	# Çizgiler alanın rüzgâr alan kenarından girer.
	var thin := Vector3(absf(flat.x), 0, absf(flat.z))
	m.emission_box_extents = zone.size / 2.0 * (Vector3.ONE - thin) + Vector3.ONE * 0.2
	m.direction = flat
	m.spread = 4.0
	m.initial_velocity_min = SPEED * 0.8
	m.initial_velocity_max = SPEED * 1.2
	m.gravity = Vector3.ZERO
	m.scale_min = 0.5
	m.scale_max = 1.5
	process_material = m
	global_position = zone.get_center() - flat * (across / 2.0 + 1.0)
	visibility_aabb = AABB(-Vector3.ONE * (across + 6.0), Vector3.ONE * (across + 6.0) * 2.0)

func _process(delta: float) -> void:
	amount_ratio = move_toward(amount_ratio, 1.0 if blowing else IDLE, delta * 1.6)
