class_name SoundLoop
extends AudioStreamPlayer3D
## Bir düğümü izleyen, yumuşak açılıp kapanan dönen ses. `Sfx.loop()` ile açılır.

const FADE := 3.0               # /sn
const WALL_CHECK := 0.25        # sn

var cue: StringName
## İzlenen düğüm; yönsüz seslerde null.
var target: Node3D
var offset := Vector3.ZERO
var base_db := 0.0
## 0-1; değişince yumuşak geçer.
var level := 1.0

var _sfx: Sfx
var _shown := 0.0
var _wall := 0.0                # 0 açık, 1 duvar arkası
var _blocked := false
var _wall_timer := 0.0
var _ending := false

func setup(sfx: Sfx, sound: StringName, follow: Node3D, at: Vector3, volume: float) -> void:
	_sfx = sfx
	cue = sound
	target = follow
	offset = at
	base_db = volume

func _ready() -> void:
	stream = _sfx.bank.pick(cue)
	attenuation_filter_cutoff_hz = 20500.0
	volume_db = AudioRules.SILENT_DB
	if is_flat():
		attenuation_model = ATTENUATION_DISABLED
		panning_strength = 0.0
		bus = &"Ambience" if cue.begins_with("ambience/") else &"Effects"
	else:
		Sfx.set_reach(self, SoundBank.reach(cue))
		bus = &"World"
		global_position = target.global_position + offset
	# Şato saatine bağlı sesler olayla birlikte başından başlar, ortam sesleri rastgele yerinden.
	play(randf() * stream.get_length() if cue.begins_with("ambience/") else 0.0)

func is_flat() -> bool:
	return SoundBank.LOOPS[cue] <= 0.0

func is_ending() -> bool:
	return _ending

## Kısılıp silinir.
func finish() -> void:
	_ending = true

func _process(delta: float) -> void:
	if not is_flat():
		if is_instance_valid(target) and target.is_inside_tree():
			global_position = target.global_position + offset
		else:
			_ending = true
	else:
		global_position = _sfx.ear()
	_shown = move_toward(_shown, 0.0 if _ending else level, FADE * delta)
	if _ending and _shown <= 0.0:
		queue_free()
		return
	_check_wall(delta)
	volume_db = maxf(base_db + linear_to_db(maxf(_shown, 0.0001)) + Sfx.WALL_DB * _wall, AudioRules.SILENT_DB)

func _check_wall(delta: float) -> void:
	if is_flat():
		return
	_wall_timer -= delta
	if _wall_timer <= 0.0:
		_wall_timer = WALL_CHECK
		_blocked = _sfx.distance_to_ear(global_position) < max_distance and _sfx.is_blocked(global_position)
		bus = &"Muffled" if _blocked else &"World"
	_wall = move_toward(_wall, 1.0 if _blocked else 0.0, FADE * delta)
