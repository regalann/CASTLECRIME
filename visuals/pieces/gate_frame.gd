class_name GateFrame
extends Node3D
## Boy kapısının önündeki lunapark girişi: şekerli direkler, cetveller, üstünde istenen boyun yazdığı tabela. Ampulleri
## kapının hâlini uzaktan söyler: beklerken sırayla yanıp söner, ölçerken koşar, boy yanlışsa kızarır, doğruysa yeşerir.
## Çarpışması yoktur. Hazine odasının kapısında yıldızların yerini taçlar alır (Treasury.signs).

const MODEL := HeightGate.MODEL
const LOCK := &"height_gate"
const SEEN := 45.0                   # m
const WARM := Color("ffd27a")
const COLORS: Dictionary[int, Color] = { LockedDoor.REFUSING: Color("ff4a3a"), Door.OPEN: Color("7dff9a"), LockedDoor.UNLOCKED: Color("7dff9a") }
## İki ampul sırasının yer değiştirme süresi (sn); 0 hepsi yanar.
const BEAT: Dictionary[int, float] = { Door.CLOSED: 0.9, LockedDoor.LISTENING: 0.18, LockedDoor.REFUSING: 0.0, Door.OPEN: 0.0, LockedDoor.UNLOCKED: 0.0 }
const BRIGHT := 2.2
const FAINT := 0.25

var _gate: HeightGate
var _paint: Array[StandardMaterial3D] = []
var _state := -1
var _turn := 0
var _left := 0.0                     # sn, sıradaki değişime kalan

static func fit(gate: HeightGate, crowned: bool) -> GateFrame:
	for child in gate.get_children():
		if child is GateFrame:
			return child
	var frame := GateFrame.new()
	frame._gate = gate
	var scene := (load(MODEL) as PackedScene).instantiate()
	for part: String in ["gate_frame", "bulbs_a", "bulbs_b"] + ([] if crowned else ["gate_stars"]):
		var piece: MeshInstance3D = scene.find_child(part, true, false)
		piece.get_parent().remove_child(piece)
		piece.owner = null
		frame.add_child(piece)
		if part.begins_with("bulbs"):
			frame._paint.append(_glass())
			piece.material_override = frame._paint[-1]
			piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			piece.visibility_range_end = SEEN
	scene.free()
	gate.add_child(frame)
	frame._light()
	return frame

## Boy kapılarının kenarları (LevelLayout.edges): o duvarı bu giriş kaplar, köşesine başka süs konmaz.
static func edges(layout: LevelLayout) -> Array[Vector4i]:
	var out: Array[Vector4i] = []
	for o in layout.openings:
		if o.lock == LOCK:
			out.append(o.key)
	return out

static func _glass() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.roughness = 0.3
	m.emission_enabled = true
	return m

func _process(delta: float) -> void:
	var state := _gate.state
	_left -= delta
	if state == _state and (_left > 0.0 or BEAT[state] == 0.0):
		return
	_state = state
	_left = BEAT[state]
	_turn = 1 - _turn
	_light()

func _light() -> void:
	var color: Color = COLORS.get(_state, WARM)
	for k in _paint.size():
		var lit: bool = BEAT.get(_state, 1.0) == 0.0 or k == _turn
		_paint[k].albedo_color = color if lit else color.darkened(0.45)
		_paint[k].emission = color
		_paint[k].emission_energy_multiplier = BRIGHT if lit else FAINT
