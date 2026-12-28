class_name CuckooView
extends BirdView
## Guguklu saat. cuckoo_clock modelinin altına konur: kuşu yayın ucuna yerleştirir,
## kapağı, yayı ve sarkacı da o oynatır. Kendi başına durursa yalnızca kuş görünür.

enum State { HIDDEN, WARNING, CALLING, HELD }

const MODEL := preload("res://assets/characters/cuckoo.glb")
const BIRD_AT := Vector3(0.0, 2.385, 0.06)
const SPRING_LENGTH := 0.30
const SPRING_IN := 1.0
const SPRING_OUT := 3.0
const SHUTTER_OPEN := -1.7
const SWING := 0.22          # sarkacın açısı (radyan)

var _shutter: Node3D
var _spring: Node3D
var _pendulum: Node3D
var _reach := Spring.new(3.6, 0.32)   # x: yayın uzunluğu, y: kapağın açıklığı

func _build() -> void:
	look_limit = Vector2(20.0, 40.0)
	_set_bird(MODEL, Vector3(0.0384, 0.068, 0.062), Vector3(0.031, 0.036, 0.025), Color("2b62ad"))
	_shutter = _body.find_child("shutter", true, false) as Node3D
	_spring = _body.find_child("bird_spring", true, false) as Node3D
	_pendulum = _body.find_child("pendulum", true, false) as Node3D
	_reach.reset(Vector3(SPRING_IN, 0.0, 0.0))

func _state_clip() -> StringName:
	return {State.WARNING: &"cuckoo_peek", State.CALLING: &"cuckoo_call", State.HELD: &"cuckoo_push"}.get(state, &"")

func _pose_body(delta: float) -> void:
	super(delta)
	if _spring == null:
		return
	var want := Vector3(SPRING_IN, 0.0, 0.0)
	match state:
		State.WARNING:
			# Kapak zıngırdar, arada bir aralanır.
			want.y = 0.10 + 0.10 * maxf(sin(_clock * 21.0), 0.0) + 0.06 * sin(_clock * 47.0)
		State.CALLING:
			want = Vector3(SPRING_OUT + 0.18 * sin(_clock * TAU / 0.375), 1.0, 0.0)
		State.HELD:
			want.y = 0.05 * maxf(sin(_clock * TAU / 0.5), 0.0)
	_reach.update(delta, want)
	# Yay geri dönerken kapak kuşun üstüne kapanmasın.
	var out := clampf(_reach.value.x, 0.9, 3.6)
	var open := clampf(maxf(_reach.value.y, smoothstep(1.05, 1.5, out)), 0.0, 1.12)
	_spring.scale.z = out
	_shutter.rotation.x = SHUTTER_OPEN * open
	_pendulum.rotation.z = sin((_clock + _seed) * PI) * SWING
	var clock := _body.global_transform
	global_transform = Transform3D(clock.basis.orthonormalized(), clock * (BIRD_AT + Vector3(0.0, 0.0, SPRING_LENGTH * out)))
	# Saat dönük kurulmuş olabilir; kuş saatle aynı yöne bakar, ayakları yerinden oynamaz.
	motion.root = global_transform
	stepper.reset(global_transform)
	pose[BirdPose.BODY].y = 0.0
