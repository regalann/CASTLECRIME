class_name VanLights
extends Node3D
## Kaçış kamyonetinin ışıkları. Kasasının ağzındaki lamba hep yanar: karanlık avluda eşyaların konacağı yer uzaktan seçilir.
## Günün hedefi dolunca kasasından konfeti fışkırır, motoru çalışır; farları yanar, egzozu tüter.

## Modelin kendi eksenlerinde; +Z kamyonetin önü.
const HEADLIGHT := Vector3(0.76, 0.87, 2.30)
const TAIL := Vector3(0.90, 0.87, -2.50)
const CARGO_LAMP := Vector3(0.0, 2.35, -2.75)
const EXHAUST := Vector3(-0.62, 0.28, -2.40)

var _engine := Node3D.new()

func _ready() -> void:
	add_child(_engine)
	_engine.hide()
	_lamp(self, CARGO_LAMP, Color("ffd9a0"), 7.5, 2.6)
	for side: float in [-1.0, 1.0]:
		_lamp(self, TAIL * Vector3(side, 1, 1), Color("ff3a26"), 1.8, 0.9)
		_beam(HEADLIGHT * Vector3(side, 1, 1))
	var smoke := Particles.smoke(12, 1.6, 0.8, Color(0.82, 0.84, 0.90, 0.35))
	var m: ParticleProcessMaterial = smoke.process_material
	m.direction = Vector3(0, 0.3, -1)
	m.spread = 12.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.0
	m.gravity = Vector3(0, 0.5, 0)
	smoke.position = EXHAUST
	smoke.visibility_range_end = 40.0
	_engine.add_child(smoke)
	EventBus.loot_total_changed.connect(_on_loot_total)

func _on_loot_total(total: int, quota: int) -> void:
	var enough := total >= quota
	if enough and not _engine.visible:
		for side: float in [-1.0, 1.0]:
			Particles.confetti(self, to_global(CARGO_LAMP * Vector3(0, 1, 1) + Vector3(side * 0.7, 0, 0)), 70, (global_basis * Vector3(side * 0.45, 1.0, -0.55)).normalized(), 9.0)
	_engine.visible = enough

func _beam(at: Vector3) -> void:
	var beam := SpotLight3D.new()
	beam.light_color = Color("fff0c4")
	beam.light_energy = 3.0
	beam.spot_range = 16.0
	beam.spot_angle = 34.0
	beam.spot_attenuation = 0.8
	beam.position = at
	beam.rotation_degrees = Vector3(-4, 180, 0)
	_engine.add_child(beam)

func _lamp(parent: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.omni_range = reach
	lamp.light_energy = energy
	lamp.position = at
	parent.add_child(lamp)
