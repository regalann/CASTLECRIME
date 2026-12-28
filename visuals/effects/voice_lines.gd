class_name VoiceLines
extends MeshInstance3D
## Konuşanın iki yanağından hecelerle fırlayan çizgiler: kalabalıkta sesin kimden geldiği görülür. Rengi sesin
## inceliğini söyler, notalarla aynıdır. Başın altına eklenir, onunla döner ve büyür.

const MOUTH := Vector3(0.0, 0.085, 0.10)       # m, baş kemiğinden
const FAN: Array[float] = [-0.55, 0.0, 0.55]   # radyan, çizgilerin yelpazesi
const FROM := 0.26          # m, ağzın ortasından
const LONG := 0.22
const WIDE := 0.027
const FORWARD := 0.35       # radyan, çizgiler öne eğilir
const SYLLABLE := Vector2(0.12, 0.27)   # sn

var talking := false

var _who: Node3D
var _age := INF
var _long := 0.0
var _loud := 1.0

static func of(head: Node3D, who: Node3D) -> VoiceLines:
	for child in head.get_children():
		if child is VoiceLines:
			return child
	var lines := VoiceLines.new()
	lines._who = who
	head.add_child(lines)
	return lines

func _ready() -> void:
	mesh = Particles.keep([&"voice lines"], _mesh)
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	position = MOUTH
	hide()

func _process(delta: float) -> void:
	_age += delta
	if _age >= _long:
		visible = talking
		if not talking:
			return
		_age = 0.0
		_long = randf_range(SYLLABLE.x, SYLLABLE.y)
		_loud = randf_range(0.75, 1.15)
		var tall: float = _who.get(&"height") if &"height" in _who else Tuning.HEIGHT_BASE
		material_override = Particles.ink(MouthEffects.note_color(tall), MouthEffects.OWN_NOTES)
	scale = Vector3.ONE * _loud * pop(_age / _long)

## Hecenin 0-1 arası anında çizgilerin büyüklüğü: çabuk açılır, ağır kapanır.
static func pop(t: float) -> float:
	return lerpf(0.55, 1.0, smoothstep(0.0, 0.25, t)) * lerpf(1.0, 0.7, smoothstep(0.5, 1.0, t))

static func _mesh() -> Mesh:
	var pen := LowPoly.new()
	for side: float in [-1.0, 1.0]:
		for tilt in FAN:
			# +Y çizginin gittiği yön: yana, yelpazesi kadar yukarı, biraz öne.
			var way := Vector3(side * cos(tilt), sin(tilt), 0.0).rotated(Vector3.UP, -side * FORWARD)
			pen.place = Transform3D(Basis(Quaternion(Vector3.UP, way)), way * FROM)
			pen.lathe(PackedVector2Array([Vector2(0.0, LONG), Vector2(WIDE, LONG * 0.72), Vector2(WIDE * 0.35, 0.0)]), 5, Color.WHITE)
	return pen.commit()
