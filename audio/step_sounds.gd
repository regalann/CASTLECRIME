class_name StepSounds
extends Node
## Oyuncuların ayak sesi. Şiddet hareketin kendisinden gelir (PlayerBody), kalınlık boydan:
## uzunun adımı yüksek, kalın ve gümbür gümbür, kısanınki ince ve hafiftir. Devinki yeri titretir.
## Hareketli modeli olan oyuncunun sesi, ayağı yere değdiği anda çıkar: kısa sık sık tıpırdar, uzun ağır ağır basar.
## Yürüyen, koşan ve sessizce (çömelerek ya da ayakta) süzülen ayağın kaydı ayrıdır.

const OWN_FEET := 2.0                 # m, kendi ayağının kulağa en çok uzaklığı; dev de kendi adımını duyar
const OWN_NEAR := 1.0                 # m, kamera ayağın bu kadar yakınında (yatayda) ise adım dinleyenindir
const HALF_RUG := 0.35                # m, halının üstünde sayılmak için en çok yükseklik farkı
## Zemin modelinin adında geçen kelime -> ses. Sıra önemlidir.
const SURFACES: Dictionary[String, StringName] = {
	"rug": &"step/carpet", "carpet": &"step/carpet", "grass": &"step/grass", "dirt": &"step/grass",
	"wood": &"step/wood", "stairs": &"step/stone", "tile": &"step/stone", "stone": &"step/stone",
}
## Yürüyüşün kayıt adına eklenen sonu; yürüme eksizdir.
const GAITS: Dictionary[MovementRules.Gait, String] = {
	MovementRules.Gait.CROUCH: "_sneak", MovementRules.Gait.SNEAK: "_sneak", MovementRules.Gait.RUN: "_run",
}
const HARD: Array[StringName] = [&"step/stone", &"step/wood"]   # keçe taban bunlarda halıya basar gibi duyulur

var _rugs: Array[Node3D] = []
var _masked := false
var _felt := false                          # üste alınan keçe taban; bütün hırsızlar giyer
var _strides := Strides.new()
var _airborne: Dictionary[int, bool] = {}   # peer -> havada; inişin sesi ayağı beklemez

@onready var _sfx: Sfx = %Sfx

func _ready() -> void:
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.noise_mask_changed.connect(func(on: bool) -> void: _masked = on)
	EventBus.castle_ready.connect(func(_day: int) -> void: _find_rugs())
	EventBus.phase_changed.connect(func(phase: EventBus.Phase, _day: int) -> void:
		if phase == EventBus.Phase.LOBBY:
			_masked = false)
	EventBus.hideout_changed.connect(func(state: Dictionary) -> void: _felt = state.upgrades.get(&"felt_soles", 0) > 0)
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _felt = false)

func _physics_process(_delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"players"):
		var body := node as PlayerBody
		if body == null or not _strides.has_feet(body):
			continue
		_airborne[body.peer_id] = not body.is_grounded()
		if _strides.stepped(body, 0.0) and body.is_grounded() and not body.is_swimming():
			_step(body, body.global_position, body.step_loudness(body.gait), body.gait)

func _on_noise_made(at: Vector3, loudness: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if kind != EventBus.NoiseKind.STEP:
		return
	var node := GameAudio.find_player(get_tree(), peer_id)
	var body := node as PlayerBody
	if body and _strides.has_feet(body) and not body.is_swimming() and not _airborne.get(peer_id, false):
		return
	# İnişte iki ayak birden sert basar; hareket de onu koşu şiddetiyle duyurur.
	var gait: Variant = MovementRules.Gait.RUN if _airborne.get(peer_id, false) else node.get(&"gait") if node else null
	_step(node, at, loudness, gait if gait != null else MovementRules.Gait.WALK)

func _step(body: Node3D, at: Vector3, loudness: float, gait: MovementRules.Gait) -> void:
	var height: float = body.height if body else Tuning.HEIGHT_BASE
	var volume := AudioRules.step_db(loudness, gait) + (AudioRules.MASKED_DB if _masked else 0.0)
	var pitch := AudioRules.step_pitch(height)
	var reach := AudioRules.step_reach(loudness)
	var floor_tag: StringName = body.floor_tag() if body and body.has_method(&"floor_tag") else &""
	var swims: bool = body and body.has_method(&"is_swimming") and body.is_swimming()
	var cue := &"step/swim" if swims else &"step/gold" if floor_tag == &"gold_floor" else surface_at(at)
	if _felt and cue in HARD:
		cue = &"step/carpet"
	var foot := volume
	if _is_own(body, at):
		at.y = maxf(at.y, minf(_sfx.ear().y - OWN_FEET, at.y + height))
		foot = AudioRules.own_step_db(volume) - Sfx.near_gain(_sfx.distance_to_ear(at), reach)
	var gait_cue := StringName(cue + GAITS.get(gait, ""))
	if gait_cue != cue and SoundBank.CUES.has(gait_cue):
		_sfx.play(gait_cue, at, foot, pitch, reach)
	else:
		_sfx.play(cue, at, foot, pitch, reach)
	var layer: float = AudioRules.GAIT_LAYER_DB.get(gait, 0.0)
	var ceiling := AudioRules.LAYER_CEILING_DB + layer
	var heavy := AudioRules.heavy_db(height)
	if heavy > AudioRules.SILENT_DB and not swims:
		_sfx.play(&"step/heavy", at, foot + heavy + layer, 1.0, reach, ceiling)
	var quake := AudioRules.quake_db(height, volume)
	if quake > AudioRules.SILENT_DB and not swims:
		_sfx.play(&"step/quake", at, quake + layer, 1.0, reach, ceiling)
	var bag := body as PlayerBody
	if bag and not swims and MovementRules.jingles(gait):
		var jingle := AudioRules.jingle_db(bag.pocket_load)
		if jingle > AudioRules.SILENT_DB:
			_sfx.play(&"item/pick_coins", at, foot + jingle, 1.0, reach)
	if floor_tag == &"creaky_floor":
		_sfx.play(&"step/creak", at, volume + layer, pitch, reach, ceiling)

## Dinleyenin kendi ayağı mı? Yalnızca kamerası gövdesinin üstündeyken: seyreden, kendi gövdesini uzaktan duyar.
func _is_own(body: Node3D, at: Vector3) -> bool:
	if body == null or not body.is_multiplayer_authority() or not get_viewport().get_camera_3d():
		return false
	var gap := _sfx.ear() - at
	return Vector2(gap.x, gap.z).length() < OWN_NEAR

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
