class_name EmoteSounds
extends Node
## Hırsızların kışkırtıcı hareketlerinin sesi. Her vuruş ayrı sestir ve hareketin başından sayılır: oyuncunun boyu
## perdeyi değiştirir, ritmi değiştirmez. Hareket kesilince kalan vuruşlar çalınmaz. Gürültü sayılmaz, kimse uyanmaz.

const CHEST := Vector3(0, 1.0, 0)     # normal boyda; boyla birlikte yükselir
const LATE := 0.15                    # sn, takılan bilgisayarda bundan fazla geciken vuruş atlanır
## Bırakılana kadar sürenler bu kadar saniyede bir başa döner.
const REPEAT: Dictionary[StringName, float] = { &"twerk": 2.0, &"chicken": 2.4 }

## Emote -> [an (sn), ses, yarım ses, dB]. Anlar animasyonun vuruşlarıdır; hareket değişirse burası da değişir.
static var hits: Dictionary[StringName, Array] = _write_hits()

var _playing: Dictionary[int, Array] = {}   # oyuncu -> [emote, geçen süre, sıradaki vuruş]

@onready var _sfx: Sfx = %Sfx

static func _write_hits() -> Dictionary[StringName, Array]:
	var middle_finger := []
	for i in 7:   # görünmez kolu kurar, parmak fırlar
		middle_finger.append([0.15 + i * 0.1, &"emote/crank", i * 1.0, 0.0])
	middle_finger.append([0.8, &"emote/ting", 0.0, 0.0])
	var nose_thumb := []
	var tune := [[0.0, 0.0], [0.35, 0.0], [0.7, -3.0], [0.98, 2.0], [1.26, 0.0], [1.61, -3.0]]   # sol sol mi la sol mi
	for note: Array in tune:
		nose_thumb.append([0.35 + note[0], &"emote/na", note[1], 0.0])
	var twerk := []
	for i in 8:
		var at := 0.25 + i * 0.25
		twerk.append([at, &"emote/bounce", -2.0 * (i % 2), 0.0])
		if i in [0, 4]:
			twerk.append([at, &"emote/kick", 0.0, 0.0])
		if i in [3, 6]:
			twerk.append([at, &"emote/clap", 3.0, -8.0])
		if i in [0, 3, 6]:
			twerk.append([at, &"emote/bass", { 0: 0.0, 3: 3.0, 6: -2.0 }[i], -2.0])
	var chicken := []
	for i in 8:
		chicken.append([0.3 + i * 0.3, &"emote/flap", 0.0, 0.0])
		if i in [0, 2, 3, 4]:
			chicken.append([0.3 + i * 0.3, &"emote/cluck", 0.0, 0.0])
		elif i == 6:
			chicken.append([0.3 + i * 0.3, &"emote/bagawk", 0.0, 0.0])
	return {
		&"middle_finger": middle_finger,
		&"nose_thumb": nose_thumb,
		&"twerk": twerk,
		&"fig": [[0.4, &"emote/smack", 0.0, 0.0]],
		&"chicken": chicken,
		&"slow_clap": range(5).map(func(i: int) -> Array: return [0.45 + i * 0.6, &"emote/clap", 0.0, 0.0]),
		&"loser": [[0.45, &"emote/whistle_down", 0.0, 0.0]],
		&"come_on": range(4).map(func(i: int) -> Array: return [0.4 + i * 0.45, &"emote/whistle_up", [0.0, 0.0, 2.0, 4.0][i], 0.0]),
	}

func _ready() -> void:
	EventBus.player_emoted.connect(_on_player_emoted)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _playing.clear())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _playing.clear())

func _on_player_emoted(peer_id: int, emote: StringName) -> void:
	_playing.erase(peer_id)
	if hits.has(emote):
		_playing[peer_id] = [emote, 0.0, 0]

func _process(delta: float) -> void:
	for peer_id: int in _playing.keys():
		var state := _playing[peer_id]
		var score: Array = hits[state[0]]
		var repeat: float = REPEAT.get(state[0], 0.0)
		state[1] += delta
		while true:
			var hit: Array = score[state[2] % score.size()]
			var late: float = state[1] - hit[0] - repeat * (state[2] / score.size())
			if late < 0.0:
				break
			if late <= LATE:
				_play(peer_id, hit)
			state[2] += 1
			if repeat == 0.0 and state[2] == score.size():
				_playing.erase(peer_id)
				break

func _play(peer_id: int, hit: Array) -> void:
	var body := GameAudio.find_player(get_tree(), peer_id)
	if body == null:
		return
	var pitch := HeightRules.voice_pitch(body.height) * pow(2.0, hit[2] / 12.0)
	_sfx.play(hit[1], body.global_position + CHEST * body.height / Tuning.HEIGHT_BASE, hit[3], pitch)
