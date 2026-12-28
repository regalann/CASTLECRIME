class_name StepSounds
extends Node
## Oyuncuların ayak sesi. Şiddet hareketin kendisinden gelir (PlayerBody), kalınlık boydan:
## uzunun adımı yüksek, kalın ve gümbür gümbür, kısanınki ince ve hafiftir.

const HALF_RUG := 0.35                # m, halının üstünde sayılmak için en çok yükseklik farkı
## Zemin modelinin adında geçen kelime -> ses. Sıra önemlidir.
const SURFACES: Dictionary[String, StringName] = {
	"rug": &"step/carpet", "carpet": &"step/carpet", "grass": &"step/grass", "dirt": &"step/grass",
	"wood": &"step/wood", "stairs": &"step/stone", "tile": &"step/stone", "stone": &"step/stone",
}

var _rugs: Array[Node3D] = []
var _masked := false

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.noise_mask_changed.connect(func(on: bool) -> void: _masked = on)
	EventBus.castle_ready.connect(func(_day: int) -> void: _find_rugs())
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.LOBBY:
			_masked = false)

func _on_noise_made(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind != EventBus.NoiseKind.STEP:
		return
	var body := GameAudio.find_player(get_tree(), peer_id)
	var height: float = body.height if body else Tuning.HEIGHT_BASE
	var volume := AudioRules.step_db(loudness) + (AudioRules.MASKED_DB if _masked else 0.0)
	var pitch := AudioRules.step_pitch(height)
	var reach := AudioRules.step_reach(loudness)
	var floor_tag: StringName = body.floor_tag() if body and body.has_method(&"floor_tag") else &""
	var swims: bool = body and body.has_method(&"is_swimming") and body.is_swimming()
	var cue := &"step/swim" if swims else &"step/gold" if floor_tag == &"gold_floor" else surface_at(at)
	_sfx.play(cue, at, volume, pitch, reach)
	var heavy := AudioRules.heavy_db(height)
	if heavy > AudioRules.SILENT_DB and not swims:
		_sfx.play(&"step/heavy", at, volume + heavy, 1.0, reach)
	if floor_tag == &"creaky_floor":
		_sfx.play(&"step/creak", at, volume, pitch, reach)

## Ayağın altındaki zeminin sesi. Zemini tanıtmak için düğüme `surface` meta'sı da yazılabilir ("carpet").
func surface_at(at: Vector3) -> StringName:
	for rug in _rugs:
		if is_instance_valid(rug) and _is_on(rug, at):
			return &"step/carpet"
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 0.3, at + Vector3.DOWN * 0.6, BodyTuning.LAYER_WORLD)
	var hit := _sfx.get_world_3d().direct_space_state.intersect_ray(query)
	var node: Node = hit.collider if hit else null
	while node:
		var label: String = node.get_meta(&"surface", node.scene_file_path.get_file())
		for word in SURFACES:
			if word in label:
				return SURFACES[word]
		node = node.get_parent()
	return &"step/stone"

func _find_rugs() -> void:
	_rugs.clear()
	var castle := GameAudio.find_castle(get_tree())
	if castle:
		for node: Node3D in castle.find_children("*", "Node3D", true, false):
			if "/rug" in node.scene_file_path:
				_rugs.append(node)

func _is_on(rug: Node3D, at: Vector3) -> bool:
	for mesh: MeshInstance3D in rug.find_children("*", "MeshInstance3D", true, false):
		var box := mesh.get_aabb()
		var local := mesh.global_transform.affine_inverse() * at
		if absf(local.y - box.end.y) < HALF_RUG and Rect2(box.position.x, box.position.z, box.size.x, box.size.z).has_point(Vector2(local.x, local.z)):
			return true
	return false
