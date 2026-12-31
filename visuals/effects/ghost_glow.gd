class_name GhostGlow
extends Node3D
## Hayaletin ışıltısı: gövdesi yarı saydamdır, gölgesi yoktur, eteğinden buğu kopar ve çevresini hafifçe aydınlatır.

const LIGHT := Color("9fc0ff")
const WISP := Color(0.72, 0.84, 1.0, 0.10)
const HEAD := 1.3    # m
const SKIRT := 0.45
const FACE_GLOW := 0.55

## Modelinde "ghost" boyası olmayan (yer tutucu) hayaletin yalnızca ışığı olur.
static func attach(ghost: Node3D) -> GhostGlow:
	for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in mesh.mesh.get_surface_count():
			var own := mesh.mesh.surface_get_material(i) as BaseMaterial3D
			if own.resource_name == "ghost":
				mesh.set_surface_override_material(i, paint())
			elif own.albedo_texture:
				mesh.set_surface_override_material(i, face_paint(own))
	var glow := GhostGlow.new()
	ghost.add_child(glow)
	return glow

static func paint() -> ShaderMaterial:
	return Particles.keep([&"ghost"], func() -> Resource:
		var m := ShaderMaterial.new()
		m.shader = preload("res://visuals/materials/ghost.gdshader")
		m.set_shader_parameter(&"atlas", preload("res://assets/textures/palette.png"))
		return m)

## Gözleriyle yanakları karanlık odada da gövdesi kadar aydınlıktır.
static func face_paint(own: BaseMaterial3D) -> BaseMaterial3D:
	return Particles.keep([&"ghost_face"], func() -> Resource:
		var m := own.duplicate() as BaseMaterial3D
		m.emission_enabled = true
		m.emission_texture = own.albedo_texture
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color.WHITE
		m.emission_energy_multiplier = FACE_GLOW
		return m)

func _ready() -> void:
	var light := OmniLight3D.new()
	light.light_color = LIGHT
	light.light_energy = 0.9
	light.omni_range = 3.5
	light.position.y = HEAD
	add_child(light)
	var wisps := Particles.smoke(12, 1.8, 0.7, WISP)
	var m: ParticleProcessMaterial = wisps.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 0.22
	m.gravity = Vector3(0, 0.25, 0)
	wisps.position.y = SKIRT
	add_child(wisps)
