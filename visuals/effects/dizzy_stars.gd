class_name DizzyStars
extends Node3D
## Sersemleyenin başında dönen yıldızlar; şato sahibinde civcivler de döner. Başın altına eklenir, onunla gezer ve
## büyür ama eğilmez; süresi dolunca kendini siler.

const STARS := 5
const CHICKS := 3
const RADIUS := 0.40       # m
const TURN := 0.9          # tur/sn
const TILT := 0.22         # rad, halkanın eğikliği
const ABOVE := 0.42        # m, kafa kemiğinden yukarısı
const POP := 0.12          # sn, belirip kaybolurken

var _left := 0.0           # sn
var _above := ABOVE
var _stars: MultiMeshInstance3D
var _chicks: MultiMeshInstance3D
var _age := 0.0

## `head`: kafanın bağlantı noktası veya yoksa canlının kendisi. Zaten dönüyorsa süresi uzar.
static func spin(head: Node3D, time: float, above := ABOVE) -> DizzyStars:
	var ring: DizzyStars
	for child in head.get_children():
		if child is DizzyStars and not child.is_queued_for_deletion():
			ring = child
	if ring:
		ring._left = maxf(ring._left, time)
		return ring
	ring = DizzyStars.new()
	ring._left = time
	ring._above = above
	head.add_child(ring)
	return ring

func _ready() -> void:
	top_level = true
	_stars = FlyerMesh.swarm(self, Particles.keep([&"dizzy star"], func() -> Mesh:
		return Particles.framed_mesh(Particles.star(0.095, 5, 0.5), 0.022)), STARS)
	_stars.material_override = Particles.ink(Color("ffd83a"), 0.4)
	for i in STARS:
		_stars.multimesh.set_instance_color(i, Color.WHITE)
	_process(0.0)

func add_chicks() -> void:
	if _chicks:
		return
	_chicks = FlyerMesh.swarm(self, Particles.keep([&"chick"], func() -> Mesh: return FlyerMesh.chick()), CHICKS)
	_chicks.material_override = Particles.keep([&"chick wings"], func() -> Resource: return FlyerMesh.wings(1.0, 26.0, 0.0, 0.03, 0.0))
	for i in CHICKS:
		_chicks.multimesh.set_instance_transform(i, Transform3D.IDENTITY)
		_chicks.multimesh.set_instance_custom_data(i, Color(RADIUS * 1.45, -TURN * 0.8, float(i) / CHICKS, 0.10))
		_chicks.multimesh.set_instance_color(i, Color("ffe23a").srgb_to_linear())

func _process(delta: float) -> void:
	_age += delta
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	var head: Node3D = get_parent()
	var tall := head.global_basis.get_scale().y
	global_transform = Transform3D(Basis.from_scale(Vector3.ONE * tall), head.global_position + Vector3.UP * _above * tall)
	var size := smoothstep(0.0, POP, _age) * smoothstep(0.0, POP, _left)
	if _chicks:
		_chicks.scale = Vector3.ONE * maxf(size, 0.01)
	var camera := get_viewport().get_camera_3d()
	var facing := camera.global_basis.orthonormalized() if camera else Basis.IDENTITY
	for i in STARS:
		var turn := TAU * (_age * TURN + float(i) / STARS)
		var at := Vector3(cos(turn), sin(turn * 2.0 + _age * 5.0) * 0.12, sin(turn)) * RADIUS
		at = at.rotated(Vector3.RIGHT, sin(_age * 2.2) * TILT).rotated(Vector3.BACK, cos(_age * 1.7) * TILT)
		# Öne gelen büyür, arkadaki küçülür: halka uzaktan da okunur.
		var near := 1.0 + 0.22 * at.dot(facing.z) / RADIUS
		_stars.multimesh.set_instance_transform(i, Transform3D(facing.rotated(facing.z, sin(_age * 6.0 + i) * 0.5).scaled(Vector3.ONE * maxf(size * near, 0.01)), at))
