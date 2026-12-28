class_name NoiseRings
extends Node3D
## Gürültünün çıktığı yerde yere yayılan halka. Büyüklüğü şiddetten gelir: kısa oyuncununki
## fincan, uzunun ağır adımı sofra kadardır. Böylece ses, kulaklıksız da okunur.

const POOL := 24
const LIFE := 0.55
const QUIET := 0.15      # bundan sessiz adım iz bırakmaz
const LOUD := 2.0        # bu şiddette renk tam uyarı rengidir
const CALM_COLOR := Color(0.75, 0.88, 1.0, 0.45)
const LOUD_COLOR := Color(1.0, 0.42, 0.16, 0.95)

var _rings: Array[MeshInstance3D] = []
var _ages: PackedFloat32Array = []
var _next := 0

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = Vector2(2, 2)
	quad.material = ShaderMaterial.new()
	(quad.material as ShaderMaterial).shader = preload("ring.gdshader")
	for i in POOL:
		var ring := MeshInstance3D.new()
		ring.mesh = quad
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ring.top_level = true
		ring.hide()
		add_child(ring)
		_rings.append(ring)
		_ages.append(1.0)

func show_noise(at: Vector3, loudness: float) -> void:
	if loudness < QUIET:
		return
	var ring := _rings[_next]
	_ages[_next] = 0.0
	_next = (_next + 1) % POOL
	var heat := clampf(loudness / LOUD, 0.0, 1.0)
	ring.global_position = at + Vector3.UP * 0.07
	ring.scale = Vector3.ONE * radius(loudness)
	ring.set_instance_shader_parameter(&"tint", CALM_COLOR.lerp(LOUD_COLOR, heat))
	ring.set_instance_shader_parameter(&"age", 0.0)
	ring.show()

## Halkanın yarıçapı (m). Duyulma mesafesinin küçültülmüş hâlidir, bire bir göstermez.
static func radius(loudness: float) -> float:
	return clampf(0.35 + sqrt(maxf(loudness, 0.0)) * 0.75, 0.35, 2.8)

func _process(delta: float) -> void:
	for i in POOL:
		if _ages[i] >= 1.0:
			continue
		_ages[i] = minf(_ages[i] + delta / LIFE, 1.0)
		_rings[i].set_instance_shader_parameter(&"age", _ages[i])
		_rings[i].visible = _ages[i] < 1.0
