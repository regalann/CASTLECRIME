class_name EffectRehearsal
extends Node3D
## Oyun açılırken her efekti bir kez, menünün arkasında oynatır. Bir görüntü ilk kez çizilirken gölgelendiricisi
## derlenir ve oyun bir an takılır; bu, soygunun ortasına değil açılışa denk gelsin. İşi bitince silinir.

const TIME := 0.7    # sn
const AHEAD := 4.0   # m, kameranın bu kadar önünde

func _ready() -> void:
	# Menünün kamerası bu düğümden sonra sahneye girebilir.
	_play.call_deferred()
	get_tree().create_timer(TIME).timeout.connect(queue_free)

func _play() -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		global_transform = camera.global_transform.translated_local(Vector3.FORWARD * AHEAD)
	var at := global_position
	Particles.burst(self, at, 2, TIME, Particles.star_mesh(0.07), Color("ffe27a"), 1.0)
	Particles.coin_burst(self, at, 2, 1.0)
	WaterSplash.burst(self, at, 1.0)
	Breakage.scatter(self, at, Vector3.ONE, &"globe")
	Breakage.shatter(self, at, Vector3.ONE)
	add_child(Particles.fire(4, TIME, 0.2))
	var notes := Particles.make(2, TIME, Particles.note_mesh(), Color.WHITE)
	notes.material_override = Particles.ink(MouthEffects.MIDDLE, MouthEffects.OWN_NOTES)
	notes.position = Vector3.RIGHT
	add_child(notes)
	add_child(HeightHose.between(self, notes))
	var rings := NoiseRings.new()
	add_child(rings)
	rings.show_noise(at, 1.0)
	var peek := PeekView.new()
	add_child(peek)
	peek.rehearse()
	DizzyStars.spin(self, TIME).add_chicks()
	Particles.flash(self, at, 0.3, Color.WHITE)
	Particles.confetti(self, at, 2, Vector3.UP, 1.0)
	Particles.streaks(self, at, 2, 0.5, 0.2, Vector3.RIGHT, Color(1, 1, 1, 0.8))
	var dizzy := DizzyView.new()
	add_child(dizzy)
	dizzy.rehearse()
	var sack := SackView.new()
	add_child(sack)
	sack.rehearse()
	for mood: MoodSign.Mood in MoodSign.Mood.values():
		var mark := MoodSign.new()
		mark.mood = mood
		add_child(mark)
	# Saklananın başı hırsız modelinden bir kez kesilir, o da burada olsun.
	var head := MeshInstance3D.new()
	head.mesh = ThiefHead.mesh()
	add_child(head)
	var halo := MeshInstance3D.new()
	halo.mesh = OwnerLantern.halo()
	add_child(halo)
	add_child(DoorGlow.strip())
	var star := ShootingStars.new()
	add_child(star)
	star.fly(0.0, 0.0, 0.0)
	# Kameranın içine girdiği arkadaşın hâli (BodyFade).
	var friend: HumanView = (load("res://animation/thief_view.tscn") as PackedScene).instantiate()
	add_child(friend)
	BodyFade.paint(friend, 0.5)
	for cue: StringName in [&"emote/flap", &"emote/bass", &"emote/clap", &"emote/ting"]:
		EmoteEffects.play(self, friend, cue)
	for paint: Material in [GhostGlow.paint(), SleepBubble.paint(), TideWater.paint(CastleTheme.new())]:
		var ball := MeshInstance3D.new()
		ball.mesh = Particles.puff_mesh(0.2)
		ball.material_override = paint
		add_child(ball)
