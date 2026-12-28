class_name SleepBubble
extends MeshInstance3D
## Uyuyanın burnunda nefesiyle şişip inen balon. Şato sahibininki evin gürültüsü arttıkça büyür, titrer ve kızarır:
## uyanmasına ne kaldığı yüzünden okunur. Uyanınca patlar. Başın altına eklenir.

const OWNER_NOSE := Vector3(0.035, 0.165, 0.235)   # m, baş kemiğinden, modelin yönünde
const OWNER_WAY := Vector3(0.18, 0.10, 1.0)
const OWNER_SIZE := 0.17
const CAT_NOSE := Vector3(0.012, 0.03, 0.215)
const CAT_WAY := Vector3(0.25, 0.25, 1.0)
const CAT_SIZE := 0.085
const LEAST := 0.12           # iniğinin, en şişkinine oranı
const DROP := Color("bfe6ff")

## Gürültünün uyandırmaya yakınlığı, 0-1.
var alarm := 0.0

var _clips: ClipPlayer
var _cycle := 1.0             # sn, bir nefes
var _nose := Vector3.ZERO
var _way := Vector3.BACK
var _size := 1.0
var _full := 0.0
var _shown := 0.0

static func on_owner(view: HumanView) -> SleepBubble:
	var bubble := _blow(view.bone_socket(&"Head"), view.clips, HumanClips.find(&"sleep").length, OWNER_NOSE, OWNER_WAY, OWNER_SIZE)
	if not EventBus.noise_meter_changed.is_connected(bubble._on_meter):
		EventBus.noise_meter_changed.connect(bubble._on_meter)
	return bubble

static func on_cat(view: CatView) -> SleepBubble:
	return _blow(view.face, view.clips, CatClips.find(&"sleep").length, CAT_NOSE, CAT_WAY, CAT_SIZE)

static func _blow(head: BoneAttachment3D, clips: ClipPlayer, cycle: float, nose: Vector3, way: Vector3, size: float) -> SleepBubble:
	for child in head.get_children():
		if child is SleepBubble:
			return child
	# Kedinin baş kemiği yan yatar; ölçüler modelin yönündedir.
	var bones: Skeleton3D = head.get_parent()
	var straight := bones.get_bone_global_rest(bones.find_bone(head.bone_name)).basis.orthonormalized().inverse()
	var bubble := SleepBubble.new()
	bubble._clips = clips
	bubble._cycle = cycle
	bubble._nose = straight * nose
	bubble._way = straight * way.normalized()
	bubble._size = size
	head.add_child(bubble)
	return bubble

static func paint() -> ShaderMaterial:
	return Particles.keep([&"bubble"], func() -> Resource:
		var m := ShaderMaterial.new()
		m.shader = preload("sleep_bubble.gdshader")
		return m)

func _ready() -> void:
	mesh = Particles.keep([&"bubble ball"], func() -> Mesh:
		var ball := SphereMesh.new()
		ball.radius = 1.0
		ball.height = 2.0
		ball.radial_segments = 20
		ball.rings = 10
		return ball)
	material_override = paint()
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	hide()

func is_up() -> bool:
	return visible

func _on_meter(value: float) -> void:
	alarm = value / Tuning.METER_MAX

func _process(delta: float) -> void:
	if not _clips.is_playing(&"sleep"):
		if visible:
			_pop()
		return
	# Verirken şişer, alırken iner; aralarda bekler.
	var breath := fposmod(_clips.time_of(&"sleep"), _cycle) / _cycle
	_full = maxf(1.0 - smoothstep(0.0, 0.32, breath), smoothstep(0.43, 0.85, breath))
	visible = true
	_shown = lerpf(_shown, alarm, 1.0 - exp(-6.0 * delta))
	var radius := _size * lerpf(LEAST, 1.0 + 0.35 * _shown, _full)
	transform = Transform3D(Basis.from_scale(Vector3.ONE * radius), _nose + _way * radius * 0.92)
	set_instance_shader_parameter(&"alarm", _shown)

func _pop() -> void:
	hide()
	_shown = 0.0
	Particles.flash(get_parent(), global_position, _size * 1.8, DROP)
	Particles.burst(get_parent(), global_position, 9, 0.45, Particles.puff_mesh(0.016), DROP, 1.7, 5.0)
