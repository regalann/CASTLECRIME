class_name Hiding
extends Node
## Kimin nerede saklandığı. Host hide_entered ve hide_exited yayar, istemcilere EventRelay götürür;
## her makine gövdeyi bu sinyallerle içeri alır ve çıkarır. Kapağın ve nefesin durumu HideSpot.state'tedir.

const SWAY := 0.007        # m, nefes alırken gözün inip kalkması
const LEAN_SPEED := 9.0    # /sn, göz kapağın aralığına bu hızda uzanır
const CALM := 4.2          # sn, sahip uyurken iki nefes arası
const SCARED := 1.8        # sn, sahip dibindeyken
const FEAR_RANGE := 9.0    # m, uyanık sahip bundan yakınsa nefesi sıklaşır

var hub: Interaction
var _spots: Dictionary[int, HideSpot] = {}
var _inside: Dictionary[int, int] = {}        # oyuncu -> yer
var _came_from: Dictionary[int, Vector3] = {} # yalnızca host
var _stowed: Dictionary[int, PlayerBody] = {} # gövdesi kapatılmış oyuncular
var _pose: Dictionary[int, int] = {}          # oyuncu -> yapmak istediği: AJAR, HOLDING, PUSHING
var _breaths: Dictionary[int, Breath] = {}
var _next_breath: Dictionary[int, float] = {} # oyuncu -> sıradaki nefesin sesine kalan süre
var _checked: Dictionary[int, int] = {}       # yalnızca host: yer -> sahibin yaptığı (HANDLE, OPENED)
var _slammed: Dictionary[int, float] = {}     # yalnızca host: yer -> kapağın açık kalacağı süre
var _holders: Dictionary[int, int] = {}       # yalnızca host: yer -> kapağı dışarıdan tutan
var _sway := 0.0

func _ready() -> void:
	EventBus.hide_entered.connect(_on_entered)
	EventBus.hide_exited.connect(_on_exited)
	EventBus.hide_spot_checked.connect(func(spot_id: int, what: int) -> void: _checked[spot_id] = what)
	EventBus.player_left.connect(func(id: int) -> void:
		_free_spot(id)
		_stowed.erase(id))

## Yeni gün: herkes dışarıda.
func clear() -> void:
	for id: int in _inside.keys():
		_free_spot(id)
	for id: int in _stowed.keys():
		_unstow(id)
	_spots.clear()
	_came_from.clear()
	_checked.clear()
	_slammed.clear()
	_holders.clear()

## _inside silinmez: soygunun ortasında katılan, kimin saklandığını şatosu kurulmadan önce öğrenir.
func build() -> void:
	_spots.clear()
	for marker: LevelMarker in get_tree().get_nodes_in_group(&"level_hide"):
		var spot := HideSpot.new()
		spot.setup(marker)
		_spots[marker.id] = spot
		hub.add_thing(StringName("hide:%d" % marker.id), spot)
		spot.global_transform = marker.global_transform

func spot(id: int) -> HideSpot:
	return _spots.get(id)

func is_hidden(peer_id: int) -> bool:
	return _inside.has(peer_id)

## Saklananın istediği: HideSpot.AJAR kapağı aralamak, HOLDING nefesini tutmak, PUSHING tutulan kapağa yüklenmek.
func set_pose(peer_id: int, pose: int) -> void:
	if is_hidden(peer_id):
		_pose[peer_id] = pose & (HideSpot.AJAR | HideSpot.HOLDING | HideSpot.PUSHING)

# --- Host ---

func enter(peer_id: int, into: HideSpot) -> void:
	var body := hub.body_of(peer_id)
	if body == null or is_hidden(peer_id):
		return
	# Büyük eşya içeri sığmaz; kapının önünde kalır ve saklananı ele verebilir.
	var big := hub.items.held(peer_id, InteractTuning.HANDS)
	if big:
		hub.items.put_down(peer_id, big)
	_came_from[peer_id] = body.global_position
	hub.move_player(peer_id, into.inside_position())
	EventBus.hide_entered.emit(into.spot_id, peer_id)

## Girdiği yere geri çıkar. to verilirse oraya (zindan).
func leave(peer_id: int, to := Vector3.INF) -> void:
	if not is_hidden(peer_id):
		return
	hub.move_player(peer_id, _came_from.get(peer_id, Vector3.ZERO) if to == Vector3.INF else to)
	_came_from.erase(peer_id)
	EventBus.hide_exited.emit(_inside[peer_id], peer_id)

## Sahip kapağı açarken içerideki onu yüzüne çarpar ve fırlar.
func slam(peer_id: int) -> void:
	var spot_id := _inside[peer_id]
	_burst_out(peer_id)
	_checked.erase(spot_id)
	EventBus.hide_slammed.emit(spot_id, peer_id)

## Kapağı ardına kadar açıp çıkar.
func _burst_out(peer_id: int, to := Vector3.INF) -> void:
	_slammed[_inside[peer_id]] = InteractTuning.SLAM_TIME
	leave(peer_id, to)

## Arkadaşı kapağı dışarıdan tutar; bir kişi yeter.
func hold_shut(peer_id: int, s: HideSpot) -> void:
	_holders.get_or_add(s.spot_id, peer_id)

## Tutan bıraktı. İçerideki o sırada yükleniyorsa dışarı kapaklanır.
func let_go(peer_id: int, s: HideSpot) -> void:
	if _holders.get(s.spot_id, 0) != peer_id:
		return
	_holders.erase(s.spot_id)
	if _pose.get(s.occupant, 0) & HideSpot.PUSHING:
		_prank(s, s.occupant, s.occupant, peer_id, InteractTuning.SHOVE_STUN_TIME)

## İçerideki yeterince yüklendi: kapak, tutanın yüzüne çarpar.
func force_out(peer_id: int) -> void:
	var s := spot(_inside[peer_id])
	var holder: int = _holders.get(s.spot_id, 0)
	_holders.erase(s.spot_id)
	_prank(s, peer_id, holder, peer_id, InteractTuning.STUN_TIME)

## Kapak çarparak açılır, içerideki kapağın önüne çıkar, fooled savrulup sersemler.
func _prank(s: HideSpot, inside: int, fooled: int, by: int, seconds: float) -> void:
	var body := hub.body_of(inside)
	_burst_out(inside, s.doorstep(InteractRules.radius_of(body)) if body else Vector3.INF)
	EventBus.noise_made.emit(s.global_position, InteractTuning.LID_LOUDNESS, EventBus.NoiseKind.ITEM, inside)
	body = hub.body_of(fooled)
	if body:
		hub.pranks.fling(body, by, InteractRules.shove_velocity(s.global_basis.z, 1.0))
		hub.pranks.stun(fooled, by, seconds)

## Kapağı şu an tutan. İçeridekinin çıkması ve sahibin gelmesi bıraktırır, uzaklaşan ve sersemleyen de bırakır.
func _holder_of(s: HideSpot) -> int:
	var id: int = _holders.get(s.spot_id, 0)
	if id and (s.occupant == 0 or _checked.get(s.spot_id, 0)):
		_holders.erase(s.spot_id)
	elif id and not hub.can_keep(id, s):
		let_go(id, s)
	return _holders.get(s.spot_id, 0)

func everyone_out() -> void:
	for id: int in _inside.keys():
		leave(id)

func _tell_states(delta: float) -> void:
	for id in _slammed:
		_slammed[id] -= delta
	for s: HideSpot in _spots.values():
		var holder := _holder_of(s)
		var now: int = _checked.get(s.spot_id, 0) | holder << HideSpot.HOLDER_SHIFT
		if _slammed.get(s.spot_id, 0.0) > 0.0:
			now = HideSpot.SLAMMED
		elif s.occupant:
			var breath := _breath_of(s.occupant)
			now |= HideSpot.HOLDING if breath.holding else 0
			now |= HideSpot.WINDED if breath.winded else 0
			now |= _pose.get(s.occupant, 0) & (HideSpot.PUSHING if holder else HideSpot.AJAR) if s.has_door() else 0
		hub.set_state(s.key, now)

func _gasp(peer_id: int, s: HideSpot) -> void:
	EventBus.noise_made.emit(s.inside_position() + Vector3.UP, InteractTuning.GASP_LOUDNESS, EventBus.NoiseKind.VOICE, peer_id)

# --- Her makinede ---

func _on_entered(spot_id: int, peer_id: int) -> void:
	_free_spot(peer_id)
	_inside[peer_id] = spot_id
	if _spots.has(spot_id):
		_spots[spot_id].set_occupant(peer_id)
	_stow(peer_id)

func _on_exited(_spot_id: int, peer_id: int) -> void:
	_free_spot(peer_id)
	_unstow(peer_id)

func _free_spot(peer_id: int) -> void:
	for record: Dictionary in [_pose, _breaths, _next_breath]:
		record.erase(peer_id)
	if not _inside.has(peer_id):
		return
	var s := spot(_inside[peer_id])
	_inside.erase(peer_id)
	if s and s.occupant == peer_id:
		s.set_occupant(0)

func _breath_of(peer_id: int) -> Breath:
	if not _breaths.has(peer_id):
		_breaths[peer_id] = Breath.new()
	return _breaths[peer_id]

## Sonradan katılanın şatosu veya gövdesi, saklanma haberinden sonra kurulabilir.
func _physics_process(delta: float) -> void:
	var me := hub.input.local_body()
	var gasping: Array[int] = []
	for id: int in _inside:
		var s := spot(_inside[id])
		if s and s.occupant != id:
			s.set_occupant(id, true)
		if not _stowed.has(id) or not is_instance_valid(_stowed[id]):
			_stow(id)
		if s == null:
			continue
		var mine := me != null and me.peer_id == id
		if mine or hub.is_host():
			var breath := _breath_of(id)
			if breath.tick(delta, _pose.get(id, 0) & HideSpot.HOLDING != 0):
				gasping.append(id)
			if mine:
				EventBus.breath_changed.emit(breath.air, breath.holding, _threat(s))
				_look_out(me, s, breath, delta)
		_breathe_aloud(id, s, delta)
	if hub.is_host():
		for id in gasping:
			_gasp(id, spot(_inside[id]))
		_tell_states(delta)

func _breathe_aloud(peer_id: int, s: HideSpot, delta: float) -> void:
	var left: float = _next_breath.get(peer_id, 1.2)
	if s.state & HideSpot.HOLDING:
		left = 0.0  # bırakınca ilk nefes hemen gelir
	else:
		left -= delta
		if left <= 0.0:
			left = _breath_period(s)
			hub.play(&"hide/breath", s.eye_position(1.0))
	_next_breath[peer_id] = left

## Sahip yaklaştıkça sıklaşır.
func _breath_period(s: HideSpot) -> float:
	return SCARED * 0.6 if s.state & HideSpot.WINDED else lerpf(CALM, SCARED, _threat(s))

## Uyanık sahibin yakınlığı: FEAR_RANGE'de 0, nefesi duyacağı uzaklıkta 1.
func _threat(s: HideSpot) -> float:
	var nearest := INF
	for lord: Node3D in get_tree().get_nodes_in_group(&"castle_owner"):
		if lord.get(&"state") != EventBus.OwnerState.SLEEPING:
			nearest = minf(nearest, lord.global_position.distance_to(s.global_position))
	return clampf(remap(nearest, FEAR_RANGE, CreatureTuning.OWNER_BREATH_RANGE + 0.4, 0.0, 1.0), 0.0, 1.0)

## Kendi gözümüz: panjurun ardından ya da kapağın aralığından.
func _look_out(body: PlayerBody, s: HideSpot, breath: Breath, delta: float) -> void:
	var rig := hub.input.rig()
	rig.tuck_in(s.facing(), deg_to_rad(s.style().turn))
	var goal := s.eye_position(body.height - BodyTuning.EYE_BELOW_TOP) - body.global_position - Vector3.UP * body.eye_height()
	if not breath.holding:
		_sway = fmod(_sway + delta / (SCARED * 0.6 if breath.winded else SCARED), 1.0)
		goal.y += sin(_sway * TAU) * SWAY * (3.0 if breath.winded else 1.0)
	rig.lean = rig.lean.lerp(goal, 1.0 - exp(-LEAN_SPEED * delta))

func _stow(peer_id: int) -> void:
	var body := hub.body_of(peer_id)
	var s := spot(_inside[peer_id])
	if body == null or s == null:
		return
	_stowed[peer_id] = body
	body.movement_enabled = false
	body.velocity = Vector3.ZERO
	body.collision_layer = 0
	body.set_physics_process(false)
	body.visible = s.style().seen
	var view := hub.items.view_of(peer_id)
	if view:
		view.hide_in(s)
	body.body_height = minf(body.body_height, (s.style().eye as Vector3).y + BodyTuning.EYE_BELOW_TOP)
	if body.is_multiplayer_authority():
		body.rotation.y = s.facing()
	if hub.input.local_body() == body:
		hub.input.rig().tuck_in(s.facing(), deg_to_rad(s.style().turn))

func _unstow(peer_id: int) -> void:
	var body: PlayerBody = _stowed.get(peer_id)
	_stowed.erase(peer_id)
	if not is_instance_valid(body):
		return
	body.movement_enabled = true
	body.collision_layer = BodyTuning.LAYER_PLAYER
	body.set_physics_process(true)
	body.show()
	if hub.input.local_body() == body:
		hub.input.rig().step_out()  # kamera dışarı çıkana kadar yeniden gizler
