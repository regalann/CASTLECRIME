class_name MouthEffects
extends Node3D
## Oyuncuların ağzından çıkanlar: soğuk şatoda nefes buharı, siste öksürük, mırıldanırken notalar.
## Notanın rengi sesin inceliğini söyler; sesle açılan kapı, cam ve ejderha ona göre davranır.

const BREATH := Color(0.92, 0.97, 1.0, 0.09)
const COUGH := Color(0.62, 0.95, 0.45, 0.20)
const THIN := Color("ffd84a")
const MIDDLE := Color("f6f1ff")
const DEEP := Color("7fa6ff")
const BREATH_EVERY := 2.4     # sn
const RUN_BREATH := 1.7       # koşan bu kat sık soluk alır
const BREATH_SIZE := 0.17     # boyun oranı
const NOTE_SIZE := 0.20
## Oyuncunun kendi ağzından çıkan bundan yakındır (m); önünü kapatmasın diye soluk görünür.
const OWN_SMOKE := 2.6
const OWN_NOTES := 1.6

## Oyuncu -> [nefesi, notaları]. İkisi de oyuncu doğunca kurulur, sonra yalnızca açılıp kapanır.
var _mouths: Dictionary[Node3D, Array] = {}

static func note_color(height: float) -> Color:
	if ObstacleRules.is_thin_voice(height):
		return THIN
	return DEEP if ObstacleRules.is_deep_voice(height) else MIDDLE

func breath_of(who: Node3D) -> GPUParticles3D:
	return _open(who)[0]

func notes_of(who: Node3D) -> GPUParticles3D:
	return _open(who)[1]

func cough(who: Node3D) -> void:
	var mouth := _mouth_at(who)
	var big := snappedf(_top(who), 0.5)
	Particles.puff(self, mouth.origin, 10, 0.3 * big, COUGH, big, Vector3.FORWARD, 25.0, OWN_SMOKE).global_basis = mouth.basis

func hum(who: Node3D, on: bool) -> void:
	_tune(who)
	notes_of(who).emitting = on

func _process(_delta: float) -> void:
	var air := get_tree().get_first_node_in_group(CastleAtmosphere.GROUP) as CastleAtmosphere
	var cold := air != null and air.theme != null and air.theme.cold
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		var breath := breath_of(who)
		breath.global_transform = _mouth_at(who)
		breath.emitting = cold and who.is_visible_in_tree()
		breath.speed_scale = RUN_BREATH if who.get(&"gait") == MovementRules.Gait.RUN else 1.0
		_resize(breath, BREATH_SIZE * _top(who))
		if notes_of(who).emitting:
			_tune(who)

## Mırıldanırken boyu değişenin notası da büyür, küçülür ve renk değiştirir.
func _tune(who: Node3D) -> void:
	var notes := notes_of(who)
	var tall: float = who.get(&"height") if &"height" in who else _top(who)
	notes.global_transform = _mouth_at(who)
	notes.material_override = Particles.ink(note_color(tall), OWN_NOTES)
	_resize(notes, NOTE_SIZE * clampf(tall, 1.0, 4.5))

func _resize(p: GPUParticles3D, size: float) -> void:
	var m: ParticleProcessMaterial = p.process_material
	m.scale_max = size
	m.scale_min = size * 0.65

func _open(who: Node3D) -> Array:
	if not _mouths.has(who):
		_mouths[who] = [_make_breath(), _make_notes()]
		for p: GPUParticles3D in _mouths[who]:
			p.emitting = false
			add_child(p)
		who.tree_exiting.connect(func() -> void:
			for p: GPUParticles3D in _mouths[who]:
				p.queue_free()
			_mouths.erase(who))
	return _mouths[who]

func _make_breath() -> GPUParticles3D:
	var p := Particles.smoke(12, BREATH_EVERY, 1.0, BREATH, OWN_SMOKE)
	# Peş peşe çıkıp uzar, sonra ara verir: her dönem tek bir nefestir.
	p.explosiveness = 0.7
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3.FORWARD
	m.spread = 14.0
	m.initial_velocity_min = 0.3
	m.initial_velocity_max = 1.1
	m.damping_min = 0.5
	m.damping_max = 0.7
	m.gravity = Vector3(0, 0.12, 0)
	return p

func _make_notes() -> GPUParticles3D:
	var p := Particles.make(5, 1.8, Particles.note_mesh(), MIDDLE)
	var m: ParticleProcessMaterial = p.process_material
	m.direction = Vector3(0, 1.0, -0.6)
	m.spread = 28.0
	m.initial_velocity_min = 0.45
	m.initial_velocity_max = 0.80
	m.gravity = Vector3(0, 0.15, 0)
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	return p

## Ağzın önü; -Z gövdenin baktığı yön.
func _mouth_at(who: Node3D) -> Transform3D:
	var top := _top(who)
	return who.global_transform.orthonormalized() * Transform3D(Basis.IDENTITY, Vector3(0, top * 0.86, -top * 0.17))

## Başın yerden yüksekliği; çömelince alçalır.
func _top(who: Node3D) -> float:
	return who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE
