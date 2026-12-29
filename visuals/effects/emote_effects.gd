class_name EmoteEffects
extends Node3D
## Hırsızların kışkırtıcı hareketlerine eşlik edenler: tavuğun uçuşan tüyleri, sallanan kalçadan çıkan notalar, parmağın
## ucundaki parıltı, alkışın yıldızları. Anlarını seslerin tablosundan (`EmoteSounds.hits`) okur, ikisi birbirinden kaymaz.

const FEATHER := Color("fff8ea")
const SPARK := Color("fff2b0")
const NOTE := 0.26          # m, normal boyda
const TOUCHING := 0.35      # m, elleri dizindeyken gelen alkış sesinin yıldızı olmaz
const FINGER := 0.20        # m, bilekten uzatılan parmağın ucuna

var _playing: Dictionary[int, Array] = {}   # oyuncu -> [emote, geçen süre, sıradaki vuruş]

func _ready() -> void:
	EventBus.player_emoted.connect(_on_player_emoted)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _playing.clear())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _playing.clear())

func _on_player_emoted(peer_id: int, emote: StringName) -> void:
	_playing.erase(peer_id)
	# Elle yapılanı kendi gözünden gören, kendi parıltısını burnunun dibinde görürdü.
	if EmoteSounds.hits.has(emote) and (peer_id != Net.my_id() or emote in Emotes.WHOLE_BODY):
		_playing[peer_id] = [emote, 0.0, 0]

func _process(delta: float) -> void:
	for peer_id: int in _playing.keys():
		var state := _playing[peer_id]
		var score: Array = EmoteSounds.hits[state[0]]
		var repeat: float = EmoteSounds.REPEAT.get(state[0], 0.0)
		state[1] += delta
		while _playing.has(peer_id):
			var hit: Array = score[state[2] % score.size()]
			if state[1] < hit[0] + repeat * (state[2] / score.size()):
				break
			state[2] += 1
			_show_hit(peer_id, hit[1])
			if repeat == 0.0 and state[2] == score.size():
				_playing.erase(peer_id)

func _show_hit(peer_id: int, cue: StringName) -> void:
	var view: HumanView = null
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		if who.get(&"peer_id") == peer_id:
			view = WorldEffects.view_of(who)
	if view:
		play(self, view, cue)

## Tek vuruşun görüntüsü.
static func play(parent: Node, view: HumanView, cue: StringName) -> void:
	var size := snappedf(maxf(view.girth, 0.3), 0.25)
	var frame := view.global_transform
	var right: Vector3 = frame * view.rig.at[HumanRig.R_HAND]
	var left: Vector3 = frame * view.rig.at[HumanRig.L_HAND]
	match cue:
		&"emote/flap":
			for hand: Vector3 in [left, right]:
				_shed(parent, hand, 2, size)
		&"emote/bagawk":
			_shed(parent, frame * view.rig.at[HumanRig.CHEST], 10, size)
		&"emote/bass":
			_note(parent, frame * view.rig.at[HumanRig.HIPS] + Vector3.UP * 0.25 * size, size, MouthEffects.MIDDLE)
		&"emote/kick":
			for foot: int in [HumanRig.L_FOOT, HumanRig.R_FOOT]:
				Particles.puff(parent, frame * view.rig.at[foot], 3, 0.24 * size, WorldEffects.DUST, 0.9 * size)
		&"emote/clap" when left.distance_to(right) < TOUCHING * size:
			Particles.burst(parent, (left + right) / 2.0, 4, 0.4, Particles.star_mesh(0.05 * size), SPARK, 1.4 * size, 1.0)
		&"emote/ting":
			Particles.flash(parent, right + frame.basis.y.normalized() * FINGER * size, 0.10 * size, SPARK)
		&"emote/smack":
			Particles.flash(parent, right, 0.09 * size, SPARK)

## Savrulup salınarak inen tüyler.
static func _shed(parent: Node, at: Vector3, amount: int, size: float) -> void:
	var p := Particles.burst(parent, at, amount, 1.7, feather_mesh(size), FEATHER, 1.5 * size)
	p.material_override = Particles.matte(FEATHER)
	p.process_material = Particles.keep([&"shed feathers", size], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material.duplicate()
		m.spread = 75.0
		m.gravity = Vector3.DOWN * 1.6
		m.damping_min = 1.2
		m.damping_max = 1.8
		m.angular_velocity_min = -150.0
		m.angular_velocity_max = 150.0
		m.particle_flag_rotate_y = true
		return m)

static func feather_mesh(size: float) -> Mesh:
	return Particles.keep([&"feather", size], func() -> Mesh:
		var outline := PackedVector2Array()
		for spot: Vector2 in [Vector2(0.0, -0.110), Vector2(0.028, -0.045), Vector2(0.036, 0.022), Vector2(0.018, 0.088), Vector2(-0.006, 0.110), Vector2(-0.028, 0.066), Vector2(-0.034, 0.0), Vector2(-0.018, -0.060)]:
			outline.append(spot * size)
		return Particles.flat_mesh(outline, true))

static func _note(parent: Node, at: Vector3, size: float, color: Color) -> void:
	var p := Particles.burst(parent, at, 1, 1.1, Particles.note_mesh(), color, 1.0)
	p.material_override = Particles.ink(color, MouthEffects.OWN_NOTES)
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	p.process_material = Particles.keep([&"emote note", size], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material.duplicate()
		m.spread = 50.0
		m.initial_velocity_min = 0.9 * size
		m.initial_velocity_max = 1.2 * size
		m.gravity = Vector3.ZERO
		m.angle_min = -15.0
		m.angle_max = 15.0
		m.angular_velocity_min = -30.0
		m.angular_velocity_max = 30.0
		m.scale_min = NOTE * size
		m.scale_max = NOTE * size * 1.2
		return m)
