class_name DragonBreath
extends BoneAttachment3D
## Ejderhanın burnundan tüten duman ve uyanınca püskürttüğü alev. Başına takılıdır, durumunu her karede gövdesinden okur.
## Yalnızca görüntüdür: alev kimseyi yakmaz.

const AWAKE := 3         # Dragon.State
## Baş kemiğine göre yerleri, modelin kendi eksenlerinde (m); +Z ejderhanın önü.
const NOSTRIL := Vector3(0.13, 0.19, 0.96)
const MOUTH := Vector3(0.0, -0.06, 0.80)
## Duruma göre soluğunu verdiği an: [hareketin süresi, başı, sonu] (sn). animation/creatures/dragon_clips.gd ile aynı.
const EXHALES: Array[Vector3] = [Vector3(5.0, 2.2, 3.7), Vector3(2.0, 0.95, 1.75), Vector3(1.6, 0.0, 0.7), Vector3(4.2, 2.3, 3.6)]
## Kükrerken ağzının açık olduğu aralık.
const ROAR := Vector2(0.85, 2.15)
const FIRE_LIGHT := 11.0
const RUMBLE := 0.07      # m, kükrerken yanındakinin ekranı bu kadar sarsılır
const RUMBLE_REACH := 32.0

var _dragon: Node3D
var _state := 0
var _since := 0.0
## Uyurken açık, huzursuzken koyu duman.
var _calm: Array[GPUParticles3D] = []
var _angry: Array[GPUParticles3D] = []
var _fire: Array[GPUParticles3D] = []
var _light := OmniLight3D.new()

## Baş kemiği olmayan (yer tutucu) modelde null döner.
static func attach(dragon: Node3D) -> DragonBreath:
	for skeleton: Skeleton3D in dragon.find_children("*", "Skeleton3D", true, false):
		var bone := skeleton.find_bone("Head")
		if bone >= 0:
			var breath := DragonBreath.new()
			breath._dragon = dragon
			skeleton.add_child(breath)
			breath.bone_idx = bone
			breath._build(skeleton.get_bone_global_rest(bone).basis.inverse())
			return breath
	return null

## Ağzından alev çıktığı an mı?
func is_roaring() -> bool:
	return _state == AWAKE and _since > ROAR.x and _since < ROAR.y

func _build(straight: Basis) -> void:
	# Kemiğin eksenleri modelinkinden farklıdır; parçalar model ekseninde durur.
	var head := Node3D.new()
	head.basis = straight
	add_child(head)
	for side: float in [-1.0, 1.0]:
		var at := NOSTRIL * Vector3(side, 1, 1)
		_calm.append(_puffs(head, at, side, Color(0.90, 0.88, 0.90, 0.15)))
		_angry.append(_puffs(head, at, side, Color(0.20, 0.17, 0.17, 0.42)))
	_fire.append(_flames(head))
	_fire.append(_haze(head))
	_fire.append(_sparks(head))
	_light.light_color = Color("ff9636")
	_light.omni_range = 18.0
	_light.position = MOUTH + Vector3(0, 0.2, 1.8)
	_light.hide()
	head.add_child(_light)

func _process(delta: float) -> void:
	var state: int = _dragon.get(&"state")
	_since = _since + delta if state == _state else 0.0
	_state = state
	var breath := EXHALES[_state]
	var turn := fmod(_since, breath.x)
	var blows := turn >= breath.y and turn < breath.z
	for puffs in _calm:
		puffs.emitting = blows and _state < 2
	for puffs in _angry:
		puffs.emitting = blows and _state >= 2
	var roars := is_roaring()
	for flames in _fire:
		flames.emitting = roars
	if roars:
		get_tree().call_group(CameraShake.GROUP, &"at", global_position, RUMBLE, RUMBLE_REACH)
	_light.light_energy = move_toward(_light.light_energy, FIRE_LIGHT * randf_range(0.75, 1.0) if roars else 0.0, delta * 60.0)
	_light.visible = _light.light_energy > 0.0

func _puffs(head: Node3D, at: Vector3, side: float, color: Color) -> GPUParticles3D:
	var p := Particles.smoke(16, 2.6, 1.1, color)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(side * 0.45, 0.25, 1.0)
	m.spread = 16.0
	m.initial_velocity_min = 0.6
	m.initial_velocity_max = 1.7
	m.damping_min = 0.6
	m.damping_max = 1.0
	m.gravity = Vector3(0, 0.5, 0)
	return _hang(p, head, at)

## Köşeli alev topları; ağızdan çıkarken küçük ve sarı, uzaklaştıkça büyüyüp kızararak söner.
func _flames(head: Node3D) -> GPUParticles3D:
	var p := Particles.fire(70, 0.8, 0.62)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, -0.12, 1)
	m.spread = 9.0
	m.initial_velocity_min = 7.0
	m.initial_velocity_max = 11.0
	m.damping_min = 5.0
	m.damping_max = 9.0
	m.gravity = Vector3(0, 2.5, 0)
	return _hang(p, head, MOUTH)

## Alevin çevresindeki kızıl ışıltı.
func _haze(head: Node3D) -> GPUParticles3D:
	var p := Particles.smoke(16, 0.9, 3.0, Color(1.0, 0.42, 0.10, 0.20))
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, 0, 1)
	m.spread = 6.0
	m.initial_velocity_min = 6.0
	m.initial_velocity_max = 9.0
	m.damping_min = 5.0
	m.damping_max = 7.0
	return _hang(p, head, MOUTH)

func _sparks(head: Node3D) -> GPUParticles3D:
	var p := Particles.make(36, 1.5, Particles.box_mesh(0.05), Color("ffb43c"))
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, 0.1, 1)
	m.spread = 22.0
	m.initial_velocity_min = 3.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, -3.5, 0)
	return _hang(p, head, MOUTH)

func _hang(p: GPUParticles3D, head: Node3D, at: Vector3) -> GPUParticles3D:
	p.emitting = false
	p.position = at
	p.visibility_aabb = AABB(Vector3(-4, -4, -2), Vector3(8, 9, 14))
	head.add_child(p)
	return p
