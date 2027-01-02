class_name LivingPieces
extends Node3D
## Şatodaki modellere can verir: dişliler döner, sarkaç sallanır, kule saati soygunun kalanını gösterir, kazan köpürür,
## şamdan yanar, değirmen un öğütür, yapraklar salınır. Modelleri dosya adından tanır; nereye konduklarını seviye planı bilir.
## Dönen parçalar gölge düşürmez: kıpırdayan gölge, yakınındaki ışıkların gölgesini her karede baştan çizdirir.

## Dişli modelleri ve dişli tezgâhının parçaları: [diş sayısı, dişlerin birbirine değdiği yarıçap (m)].
const GEARS: Dictionary[StringName, Array] = {
	&"gear_large": [24, 1.065], &"gear_medium": [15, 0.665], &"gear_small": [9, 0.405],
	&"cog_1": [16, 0.3425], &"cog_2": [10, 0.2225], &"cog_3": [11, 0.2425],
}
const TEETH_PER_SECOND := 0.8
const TOUCH := 0.04             # m, dişlilerin birbirine geçmiş sayıldığı pay
const PENDULUM_TIME := 3.7      # sn, 3,4 m'lik sarkacın gidip gelmesi
const PENDULUM_SWING := 0.20    # rad
const WHEEL_TIME := 9.0
const WHEEL_SWING := 0.5
## Değirmenin içinde kanatlarla dönen parçalar: [eksen, kanat bir tur atarken attığı tur].
const MILLWORK: Dictionary[StringName, Array] = {
	&"wind_shaft": [Vector3.BACK, 1.0], &"main_shaft": [Vector3.UP, 2.0], &"lay_shaft": [Vector3.RIGHT, -6.0], &"runner_stone": [Vector3.UP, 3.0],
}
## Kazanların rengi, yerlerine göre sırayla.
const BREWS: Array[Color] = [Color("7dff4a"), Color("c46bff"), Color("ff8a3c"), Color("4affd2")]
const STEAM := Color(0.92, 0.95, 1.0, 0.30)
const SMOKE := Color(0.80, 0.80, 0.84, 0.45)
const FLOUR := Color("f6eedd")
const GRAIN := Color("e0ab45")
const FLOAT_LOW := 0.035       # m, kuruyken şamandıranın yerden yüksekliği
const NOTE := Color("ffe27a")

class Gear:
	var node: Node3D
	var teeth: int
	var radius: float
	var start: float     # rad
	var way := 1.0       # 1 saat yönünün tersi, -1 saat yönü

	func _init(p_node: Node3D, model: StringName) -> void:
		node = p_node
		teeth = GEARS[model][0]
		radius = GEARS[model][1]
		start = node.rotation.z

	## `at` noktasının yönü, dişlinin kendi eksenlerinde: ilk dişten kaç diş ötede, 0-1.
	func phase_toward(at: Vector3) -> float:
		var local := node.to_local(at)
		return fposmod((atan2(local.y, local.x) - PI / 2.0) * teeth / TAU, 1.0)

## Suyun yüksekliği buradan okunur; üste yoktur.
var zones: HazardZones

var _gears: Array[Gear] = []
## Düğüm -> [süre, genlik].
var _swinging: Dictionary[Node3D, Array] = {}
## Düğüm -> MILLWORK satırı.
var _millwork: Dictionary[Node3D, Array] = {}
## Su cetvellerinin şamandıraları.
var _floats: Array[Node3D] = []
var _hour_hands: Array[Node3D] = []
var _minute_hands: Array[Node3D] = []
var _minutes_left := Tuning.HEIST_TIME / 60.0
var _shown_minutes := _minutes_left
var _time := 0.0
var _brews := 0
## Ağaçlarla çalıların malzemeleri; ağacı olmayan şatoda boş.
var _leaves: Array[ShaderMaterial] = []

func _ready() -> void:
	EventBus.heist_time_changed.connect(func(left: int) -> void: _minutes_left = left / 60.0)

func setup(castle: Node3D, lights: CastleLights) -> void:
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := StringName(piece.scene_file_path.get_file().get_basename())
		match model:
			&"gear_large", &"gear_medium", &"gear_small":
				_still_shadow(piece)
				_gears.append(Gear.new(piece, model))
			&"tree", &"hedge":
				var body: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
				for surface in body.mesh.get_surface_count():
					var paint := body.get_surface_override_material(surface) as ShaderMaterial
					if paint and paint not in _leaves:
						_leaves.append(paint)
			&"clockwork_box":
				for cog: StringName in [&"cog_1", &"cog_2", &"cog_3"]:
					_gears.append(Gear.new(_part(piece, cog), cog))
			&"pendulum_great":
				_still_shadow(piece)
				_swinging[piece] = [PENDULUM_TIME, PENDULUM_SWING]
			&"ship_wheel":
				_swinging[_part(piece, &"wheel")] = [WHEEL_TIME, WHEEL_SWING]
			&"bell_great", &"gong_stand":
				var ringing := RingingPiece.new()
				add_child(ringing)
				ringing.setup(_part(piece, &"bell" if model == &"bell_great" else &"gong"), piece.find_child("clapper", true, false) as Node3D)
			&"tide_gauge":
				_floats.append(_part(piece, &"marker"))
			&"clock_face_large":
				_hour_hands.append(_part(piece, &"hour_hand"))
				_minute_hands.append(_part(piece, &"minute_hand"))
			&"cauldron":
				_boil(piece)
			&"alembic":
				_rise(piece, Vector3(0.20, 0.28, 0.0), 4, 0.22, Color(BREWS[1], 0.45), 0.02)
			&"cooking_pot":
				_rise(piece, Vector3(0, 0.2, 0), 7, 0.42, STEAM, 0.08)
			&"kitchen_stove":
				_shine(piece, Vector3(-0.18, 0.5, 0.75), Color("ff8a3c"), 3.0, 0.8)
			&"toy_train":
				_rise(piece, Vector3(0, 0.92, 1.12), 6, 0.45, SMOKE, 0.02)
			&"candelabra_floor":
				lights.add_lamp(&"candle", piece.global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0)))
				lights.add_candles(piece.find_child(PieceLooks.FLAMES, true, false) as MeshInstance3D)
			&"gold_pile_large":
				_glitter(piece, Vector3(1.5, 0.5, 1.5), 20)
			&"gold_pile_small":
				_glitter(piece, Vector3(0.6, 0.2, 0.6), 6)
			&"mill_gears", &"millstones":
				for part in MILLWORK:
					var turning := piece.find_child(part, true, false) as Node3D
					if turning:
						_still_shadow(turning)
						_millwork[turning] = MILLWORK[part]
				if model == &"millstones":
					_pour(piece, Vector3(0.0, 1.38, -0.08), 0.3, GRAIN)
					_pour(piece, Vector3(0.0, 0.49, 0.86), 0.1, FLOUR)
					_rise(piece, Vector3(0.0, 0.42, 0.95), 4, 0.36, Color(FLOUR, 0.22), 0.14, 0.12)
			&"radio":
				_sing(piece, Vector3(0.0, 0.45, 0.1))
			&"getaway_van":
				var van := VanBody.new()
				add_child(van)
				van.setup(piece)
				if castle is Level:
					van.haul.study(castle)
	mesh(_gears)

func _process(delta: float) -> void:
	_time += delta
	for paint in _leaves:
		paint.set_shader_parameter(&"wind_time", _time)
	for gear in _gears:
		gear.node.rotation.z = gear.start + gear.way * TAU * fposmod(_time * TEETH_PER_SECOND / gear.teeth, 1.0)
	for part in _millwork:
		part.basis = Basis(_millwork[part][0], MillHouse.angle(_time) * float(_millwork[part][1]))
	for part in _swinging:
		var swing := _swinging[part]
		part.rotation.z = sin(_time * TAU / float(swing[0])) * float(swing[1])
	for duck in _floats:
		var water := zones.tide_height() if zones else 0.0
		var afloat := smoothstep(0.0, 0.3, water)
		duck.position.y = maxf(water + sin(_time * 2.1) * 0.02 * afloat, FLOAT_LOW)
		duck.rotation = Vector3(0, sin(_time * 0.7) * 0.7, sin(_time * 1.7) * 0.07) * afloat
	_shown_minutes = lerpf(_shown_minutes, _minutes_left, minf(delta * 4.0, 1.0))
	for hand in _minute_hands:
		hand.rotation.z = minute_angle(_shown_minutes)
	for hand in _hour_hands:
		hand.rotation.z = minute_angle(_shown_minutes) / 12.0

## Akrep ve yelkovan önden bakınca saat yönünde ilerler; süre bitince ikisi de tam yukarıyı gösterir.
static func minute_angle(minutes_left: float) -> float:
	return minutes_left / 60.0 * TAU

## Birbirine değen dişliler ters yöne döner ve dişleri ötekinin boşluğuna denk gelerek başlar.
static func mesh(gears: Array[Gear]) -> void:
	var waiting := gears.duplicate()
	while not waiting.is_empty():
		var train: Array[Gear] = [waiting.pop_front()]
		while not train.is_empty():
			var gear: Gear = train.pop_back()
			for other: Gear in waiting.duplicate():
				var to := gear.node.to_local(other.node.global_position)
				if absf(to.z) > TOUCH or absf(Vector2(to.x, to.y).length() - gear.radius - other.radius) > TOUCH:
					continue
				var gap := gear.phase_toward(other.node.global_position) + other.phase_toward(gear.node.global_position) - 0.5
				other.node.rotate_object_local(Vector3.BACK, gap * TAU / other.teeth)
				other.start = other.node.rotation.z
				other.way = -gear.way
				waiting.erase(other)
				train.append(other)

func _boil(cauldron: Node3D) -> void:
	var color := BREWS[_brews % BREWS.size()]
	_brews += 1
	var brew := _part(cauldron, &"brew") as MeshInstance3D
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color.darkened(0.45)
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = 0.55
	brew.material_override = paint
	_shine(cauldron, Vector3(0, 1.5, 0), color, 5.0, 1.5)
	_shine(cauldron, Vector3(0, 0.25, 0.75), Color("ff8a3c"), 2.5, 0.8)
	_rise(cauldron, Vector3(0, 1.05, 0), 16, 1.1, Color(color, 0.22), 0.30)
	var bubbles := Particles.make(10, 1.1, Particles.puff_mesh(0.07), color.lightened(0.25))
	var m: ParticleProcessMaterial = bubbles.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_RING
	m.emission_ring_axis = Vector3.UP
	m.emission_ring_radius = 0.40
	m.emission_ring_height = 0.0
	m.gravity = Vector3.ZERO
	m.direction = Vector3.UP
	m.initial_velocity_min = 0.02
	m.initial_velocity_max = 0.06
	m.scale_min = 0.5
	_attach(bubbles, cauldron, Vector3(0, 0.98, 0))

## Yükselip dağılan duman veya buğu. `spread` çıktığı ağzın yarıçapıdır.
func _rise(piece: Node3D, at: Vector3, amount: int, size: float, color: Color, spread: float, speed := 0.5) -> void:
	var puffs := Particles.smoke(amount, 2.8, size, color)
	var m: ParticleProcessMaterial = puffs.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = spread
	m.spread = 12.0
	m.initial_velocity_min = speed * 0.5
	m.initial_velocity_max = speed
	_attach(puffs, piece, at)

## Oluktan `fall` metre aşağıya akan un ya da buğday.
func _pour(piece: Node3D, at: Vector3, fall: float, color: Color) -> void:
	var p := Particles.make(14, sqrt(fall / 4.9), Particles.box_mesh(0.016), color)
	p.material_override = Particles.matte(color)
	var m: ParticleProcessMaterial = p.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.045, 0.005, 0.02)
	m.gravity = Vector3.DOWN * 9.8
	_attach(p, piece, at)

## Çalan radyodan ara ara süzülen notalar.
func _sing(piece: Node3D, at: Vector3) -> void:
	var notes := Particles.make(2, 2.8, Particles.note_mesh(), NOTE)
	var m: ParticleProcessMaterial = notes.process_material
	m.direction = Vector3(0.35, 1.0, 0.35)
	m.spread = 22.0
	m.initial_velocity_min = 0.22
	m.initial_velocity_max = 0.38
	m.gravity = Vector3.ZERO
	m.angle_min = -14.0
	m.angle_max = 14.0
	m.scale_min = 0.13
	m.scale_max = 0.18
	notes.material_override = Particles.ink(NOTE, MouthEffects.OWN_NOTES)
	notes.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	_attach(notes, piece, at)

func _glitter(piece: Node3D, half: Vector3, amount: int) -> void:
	var stars := Particles.make(amount, 0.9, Particles.star_mesh(0.08), Color("ffe27a"))
	var m: ParticleProcessMaterial = stars.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	m.emission_sphere_radius = 1.0
	m.emission_shape_scale = half
	m.gravity = Vector3.ZERO
	stars.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	_attach(stars, piece, Vector3(0, half.y * 0.6, 0))

func _shine(piece: Node3D, at: Vector3, color: Color, reach: float, energy: float) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.omni_range = reach
	light.light_energy = energy
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	add_child(light)
	light.global_position = piece.global_transform * at

func _attach(p: GPUParticles3D, piece: Node3D, at: Vector3) -> void:
	p.visibility_range_end = 30.0
	add_child(p)
	p.global_transform = piece.global_transform * Transform3D(Basis.IDENTITY, at)

func _part(piece: Node3D, part_name: StringName) -> Node3D:
	var part := piece.find_child(part_name, true, false) as Node3D
	_still_shadow(part)
	return part

func _still_shadow(node: Node3D) -> void:
	for mesh: Node in [node] + node.find_children("*", "MeshInstance3D", true, false):
		if mesh is MeshInstance3D:
			(mesh as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
