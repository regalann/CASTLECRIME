class_name Sfx
extends Node3D
## Bütün ses efektlerini çalar. Tek seferlik sesler ortak bir oynatıcı havuzundan çıkar;
## havuz doluysa en eskisi susar. Duvarın arkasındaki ses hem kısılır hem boğulur.

signal played(cue: StringName, at: Vector3, volume_db: float, pitch: float)

const VOICES := 28
const FLAT_VOICES := 8
const NEAR := 3.0               # m, bu yakınlıkta ses tam düzeyindedir
const WALL_DB := -5.0
const EAR_GAP := 0.6            # m, ses kaynağının içinde durduğu eşya veya duvar engel sayılmasın

var bank := SoundBank.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _flat: Array[AudioStreamPlayer] = []
var _next := 0
var _next_flat := 0

func _ready() -> void:
	for i in VOICES:
		var voice := AudioStreamPlayer3D.new()
		voice.attenuation_filter_cutoff_hz = 20500.0  # uzaklık boğmaz, duvar boğar
		add_child(voice)
		_voices.append(voice)
	for i in FLAT_VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_flat.append(voice)
	EventBus.sound_requested.connect(func(cue: StringName, at: Vector3) -> void: play(cue, at))

## Dünyadaki bir noktadan çalar. reach 0 ise sesin kendi uzaklığı kullanılır.
func play(cue: StringName, at: Vector3, volume_db := 0.0, pitch := 1.0, reach := 0.0) -> void:
	if not SoundBank.CUES.has(cue):
		push_error("Bilinmeyen ses: %s" % cue)
		return
	if reach <= 0.0:
		reach = SoundBank.reach(cue)
	if reach <= 0.0:
		play_flat(cue, volume_db, pitch)
		return
	played.emit(cue, at, volume_db, pitch)
	if distance_to_ear(at) > reach:
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	var blocked := is_blocked(at)
	voice.stream = bank.pick(cue)
	voice.global_position = at
	voice.volume_db = volume_db + (WALL_DB if blocked else 0.0)
	voice.pitch_scale = pitch * bank.random_pitch(cue)
	voice.bus = &"Muffled" if blocked else &"World"
	set_reach(voice, reach)
	voice.play()

## Yönsüz çalar: arayüz, saat, herkesin duyduğu haberler.
func play_flat(cue: StringName, volume_db := 0.0, pitch := 1.0) -> void:
	if not SoundBank.CUES.has(cue):
		push_error("Bilinmeyen ses: %s" % cue)
		return
	played.emit(cue, Vector3.INF, volume_db, pitch)
	var voice := _flat[_next_flat]
	_next_flat = (_next_flat + 1) % FLAT_VOICES
	voice.stream = bank.pick(cue)
	voice.volume_db = volume_db
	voice.pitch_scale = pitch * bank.random_pitch(cue)
	voice.bus = &"Interface" if cue.begins_with("ui/") else &"Effects"
	voice.play()

## Bir düğümü izleyen, dönen ses. Düğüm silinince kendiliğinden susar.
func loop(cue: StringName, target: Node3D, offset := Vector3.ZERO, volume_db := 0.0) -> SoundLoop:
	var emitter := SoundLoop.new()
	emitter.setup(self, cue, target, offset, volume_db)
	add_child(emitter)
	return emitter

static func set_reach(voice: AudioStreamPlayer3D, reach: float) -> void:
	voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	voice.unit_size = maxf(reach / 5.0, NEAR)
	voice.max_distance = reach

## Dinleyen kulak: açık olan kamera.
func ear() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera else Vector3.ZERO

func distance_to_ear(at: Vector3) -> float:
	return ear().distance_to(at)

## Kulakla kaynak arasında duvar, zemin veya kapı var mı?
func is_blocked(at: Vector3) -> bool:
	var from := ear()
	var gap := at - from
	if gap.length() <= EAR_GAP * 2.0:
		return false
	var query := PhysicsRayQueryParameters3D.create(from, at - gap.normalized() * EAR_GAP, BodyTuning.LAYER_WORLD)
	return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
