class_name HideSpot
extends Interactable
## Oyuncunun içine girdiği yer: sandık, yatak altı, dolap, perde.

## Durum bitleri. Host belirler, her makine kapakları ve sesleri buna göre oynatır.
const AJAR := 1      ## saklanan kapağı aralıyor: iyi görür, ama görülür
const HOLDING := 2   ## saklanan nefesini tutuyor
const WINDED := 4    ## nefesi yetmedi, soluk soluğa
const HANDLE := 8    ## şato sahibi kapağı tuttu, açmak üzere
const OPENED := 16   ## şato sahibi açtı
const SLAMMED := 32  ## içerideki kapağı sahibin ya da arkadaşının yüzüne çarpıp fırladı
const PUSHING := 64  ## içerideki, dışarıdan tutulan kapağa yükleniyor
const HOLDER_SHIFT := 7  ## bu bitten yukarısı: kapağı dışarıdan tutan arkadaşın kimliği

## Tür başına ölçüler (m). depth: ortasından ön yüzüne; aim: nişanın yüksekliği; top: üstünden de uzanılabilen
## alçak yerlerin üst yüzü, 0 ise yalnızca önden girilir; stand: gövdenin durduğu yer;
## eye: gözün yeri; lean: kapak aralıkken gözün yeri; turn: başın dönüşü (derece);
## seen: gövde dışarıdan da görünür mü (aralıktan, kapak açılınca, yatağın altından).
const STYLES: Dictionary[StringName, Dictionary] = {
	&"chest": { "depth": 0.45, "aim": 0.5, "top": 1.05, "stand": Vector3(0, 0.06, -0.05), "turn": 70.0, "seen": false,
			"eye": Vector3(0.36, 0.80, 0.24), "lean": Vector3(0.36, 0.92, 0.30) },  # kapağın ortasındaki kilidin yanından bakar
	&"bed": { "depth": 1.2, "aim": 0.4, "top": 0.9, "stand": Vector3(0, 0, 0.86), "turn": 100.0, "seen": true, "eye": Vector3(0, 0.30, 0.6) },
	&"wardrobe": { "depth": 0.42, "aim": 1.2, "top": 0.0, "stand": Vector3(0, 0.10, 0), "turn": 60.0, "seen": true,
			"eye": Vector3(0.21, 1.87, 0.02), "lean": Vector3(0, 1.87, 0.34) },  # kapağın birinin panjurundan bakar, ortadaki dikmeden değil
	&"curtain": { "depth": 0.18, "aim": 1.3, "top": 0.0, "stand": Vector3(0, 0, 0.18), "turn": 100.0, "seen": false, "eye": Vector3(0, 2.6, 0.18) },
}
## Kapak -> [özellik, içeride biri varken, aralık, ardına kadar açık] (radyan).
const PARTS: Dictionary[String, Array] = {
	"wardrobe_door_left": ["rotation:y", 0.0, -0.75, -1.75],
	"wardrobe_door_right": ["rotation:y", 0.0, 0.75, 1.75],
	"chest_lid": ["rotation:x", -0.14, -0.5, -1.4],
}
const SWING := 1.3          # girip çıkarken kapaklar bu kadar açılır (radyan)
const RATTLE := 0.3         # sn, içeriden yüklenilen kapağın iki sarsılması arası
const RATTLE_FAR := Vector2(0.04, 0.3)  # radyan, ilk ve son sarsılma: tutan, ne zaman açılacağını buradan anlar
## Dolabın panjurunda aralıkların ortası: en alttaki ve aralarındaki uzaklık (m).
const GAP := Vector2(0.37, 0.10)

var tag: StringName
var spot_id := 0
var max_height := INF
var occupant := 0
var marker: LevelMarker

var _shoes: Node3D
var _parts: Dictionary[Node3D, Array] = {}
var _moving: Tween
var _was := 0
var _opened_at := 0

func setup(from: LevelMarker) -> void:
	marker = from
	tag = from.tag
	spot_id = from.id
	max_height = from.max_height
	for part: String in PARTS:
		var node := marker.find_child(part, true, false) as Node3D
		if node:
			_parts[node] = PARTS[part]
			_leave_wall(node)

func style() -> Dictionary:
	return STYLES.get(tag, STYLES[&"wardrobe"])

func has_door() -> bool:
	return not _parts.is_empty()

## Kapağı dışarıdan tutan arkadaş; yoksa 0.
func holder() -> int:
	return state >> HOLDER_SHIFT

## Kapağı dışarıdan tutan iki elin ortası, dünyada. Alçak kapağa üstünden bastırılır.
func grip(standing: float) -> Vector3:
	var s := style()
	return global_transform * Vector3(0.0, clampf(standing * 0.7, 0.3, 1.7) if s.top == 0.0 else s.top - 0.1, s.depth)

## Kapağın önünde, bu genişlikteki gövdenin duracağı yer.
func doorstep(radius: float) -> Vector3:
	return global_transform * Vector3(0.0, 0.05, style().depth + radius + 0.05)

## Saklananın durduğu yer.
func inside_position() -> Vector3:
	return global_transform * (style().stand as Vector3)

## Dışarı bakan gövdenin dönüşü. Noktanın +Z yönü çıkıştır, gövde -Z'ye bakar.
func facing() -> float:
	return global_rotation.y + PI

## Saklananın gözü, dünyada. standing_eye: ayaktayken göz yüksekliği; alçak yerde herkes aynı yerden bakar.
func eye_position(standing_eye: float) -> Vector3:
	var s := style()
	var at: Vector3 = s.lean if state & AJAR and s.has("lean") else s.eye
	if s.top == 0.0:  # ayakta durulan yer
		at.y = minf(standing_eye + s.stand.y, at.y)
	if tag == &"wardrobe":
		# Panjurun tahtası gözün hizasına gelmesin: en yakın aralıktan bakar.
		at.y = GAP.x + roundf((at.y - GAP.x) / GAP.y) * GAP.y
	return global_transform * at

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var subject := StringName("HIDE_" + String(tag).to_upper())
	if occupant == body.peer_id:
		# Uzaktaki oyuncunun tuşu, kapak açıldıktan hemen sonra gelebilir.
		if state & OPENED and Time.get_ticks_msec() - _opened_at > (InteractTuning.SLAM_LATE if slack > 0.0 else 0):
			return null
		var out := InteractOffer.new(_way_out(), subject)
		out.anywhere = true
		if out.action == InteractOffer.FORCE_OUT:
			out.hold_time = _lid_time()
		return out
	var s := style()
	var at := body.global_position
	var depth: float = s.depth
	if absf(at.y - global_position.y) > 1.0 \
			or InteractRules.flat_distance(at, global_position) > depth + InteractTuning.ARM - 0.2 + slack:
		return null
	var front := global_transform * Vector3(0.0, 0.5, depth + 0.1)
	var blocked := InteractRules.out_of_sight(body, front)
	if blocked and s.top > 0.0:
		blocked = InteractRules.out_of_sight(body, global_transform * Vector3(0.0, s.top + 0.1, 0.0))
	if blocked:
		return null
	var o := InteractOffer.new(InteractOffer.HIDE, subject)
	o.aimed(global_transform * Vector3(0.0, s.aim, depth * 0.5), maxf(InteractTuning.AIM_SPOT, depth))
	if occupant != 0:
		if not has_door() or state & (HANDLE | OPENED) or holder() not in [0, body.peer_id]:
			return o.block(InteractOffer.OCCUPIED)
		o.action = InteractOffer.HOLD_SHUT
		o.sustained = true
		return o
	if body.height > max_height + 0.001:
		return o.block(InteractOffer.TOO_TALL, max_height)
	return o

func _way_out() -> StringName:
	if state & (HANDLE | OPENED):
		return InteractOffer.SLAM if has_door() else InteractOffer.LEAP
	return InteractOffer.FORCE_OUT if holder() else InteractOffer.LEAVE_HIDE

func _lid_time() -> float:
	var outside := hub.body_of(holder())
	var inside := hub.body_of(occupant)
	return InteractRules.lid_time(outside.height / inside.height if outside and inside else 1.0)

func perform(peer_id: int) -> void:
	if occupant == 0:
		hub.hiding.enter(peer_id, self)
	elif occupant != peer_id:
		hub.hiding.hold_shut(peer_id, self)
	elif state & (HANDLE | OPENED):
		hub.hiding.slam(peer_id)
	elif holder():
		hub.hiding.force_out(peer_id)
	else:
		hub.hiding.leave(peer_id)

func release(peer_id: int) -> void:
	hub.hiding.let_go(peer_id, self)

# --- Her makinede ---

## Kapaklar açılır, sonra kapanır.
func set_occupant(peer_id: int, sudden := false) -> void:
	occupant = peer_id
	if tag == &"curtain":
		_show_shoes(peer_id != 0)
	if sudden:
		_swing([[_rest(), 0.0]])
	else:
		_swing([[SWING, 0.14], [SWING, 0.2], [_rest(), 0.24]])

func on_state_changed(sudden: bool) -> void:
	var on := state & ~_was
	var off := _was & ~state
	var held := _was >> HOLDER_SHIFT
	_was = state
	EventBus.hide_state_changed.emit(spot_id, state)
	if holder() != held:
		var friend := hub.body_of(holder())
		EventBus.hide_held.emit(spot_id, holder(), grip(friend.body_height if friend else Tuning.HEIGHT_BASE))
	if sudden:
		_swing([[_rest(), 0.0]])
		return
	if on & OPENED:
		_opened_at = Time.get_ticks_msec()
	if on & SLAMMED:
		_swing([[SWING, 0.06], [SWING, 0.5], [_rest(), 0.35]])
	elif on & HANDLE:  # sahip açmadan önce yoklar: kapak durduğu yerde titrer
		var at := _rest()
		_swing([[at, 0.08, 0.06], [at, 0.08], [at, 0.08, 0.06], [at, 0.28], [at, 0.08, 0.08], [at, 0.08], [at, 0.08, 0.08], [at, 0.08]])
	elif on & OPENED:
		_swing([[_rest(), 0.22]])
	elif off & OPENED:  # içeridekini çekip çıkarırken açık kalır
		_swing([[SWING, 0.1], [SWING, 0.4], [_rest(), 0.35]])
	elif on & PUSHING:
		_rattle()
	elif holder() != held or off & PUSHING:
		_swing([[_rest(), 0.1 if holder() else 0.3]])
	elif (on | off) & AJAR or off & HANDLE:
		_swing([[_rest(), 0.3]])
	if has_door() and (on & (AJAR | HANDLE | OPENED) or off & (AJAR | OPENED)):
		hub.play(&"hide/creak", global_position + Vector3.UP)
	if holder() and not held:
		hub.play(&"door/close", global_position + Vector3.UP)
	if on & HOLDING:
		hub.play(&"hide/hold", eye_position(1.0))
	if on & WINDED:
		hub.play(&"hide/gasp", eye_position(1.0))

## Kapakların durduğu yer: PARTS'taki sıra ya da, 0'dan büyükse, açı.
func _rest() -> float:
	if state & OPENED:
		return -3.0
	if state & AJAR:
		return -2.0
	return -1.0 if occupant and not holder() else 0.0

func _angle(rule: Array, step: Array) -> float:
	var way: float = step[0]
	var out := signf(rule[2])
	return (way * out if way >= 0.0 else rule[int(-way)] as float) + (step[2] * out if step.size() > 2 else 0.0)

## Açılan kapağın çarpışması kapalı yerinde kalır. Yoksa kapanan kapak önündekini içeri iter, o da orada kalır.
func _leave_wall(part: Node3D) -> void:
	for body: Node3D in part.find_children("*", "StaticBody3D", true, false):
		var at := body.global_transform
		body.top_level = true
		body.global_transform = at

func _rattle() -> void:
	var steps := []
	var times := ceili(_lid_time() / RATTLE)
	for n in times:
		steps.append([0.0, RATTLE * 0.3, lerpf(RATTLE_FAR.x, RATTLE_FAR.y, float(n) / times)])
		steps.append([0.0, RATTLE * 0.3, 0.0, &"item/hit_wood"])
		steps.append([0.0, RATTLE * 0.4])
	_swing(steps)

## steps: sırayla [nereye, sürede, o yerden biraz daha dışarı (radyan), varınca çıkan ses]; son ikisi isteğe bağlı.
func _swing(steps: Array) -> void:
	if _moving:
		_moving.kill()
		_moving = null
	if _parts.is_empty():
		return
	if steps[0][1] <= 0.0 or not is_inside_tree():
		for node in _parts:
			node.set_indexed(NodePath(_parts[node][0]), _angle(_parts[node], steps[0]))
		return
	_moving = create_tween().set_parallel()  # iki kanat birlikte, adımlar sırayla
	for step: Array in steps:
		_moving.chain()
		for node in _parts:
			_moving.tween_property(node, NodePath(_parts[node][0]), _angle(_parts[node], step), step[1])
		if step.size() > 3:
			_moving.chain().tween_callback(hub.play.bind(step[3], global_position + Vector3.UP))

## Perde yere değmez: saklananın ayakkabıları altından görünür.
func _show_shoes(on: bool) -> void:
	if _shoes == null and on:
		_shoes = Node3D.new()
		var leather := StandardMaterial3D.new()
		leather.albedo_color = Color(0.20, 0.13, 0.10)
		for side: float in [-0.11, 0.11]:
			var shoe := MeshInstance3D.new()
			shoe.mesh = CapsuleMesh.new()
			shoe.mesh.radius = 0.055
			shoe.mesh.height = 0.30
			shoe.mesh.material = leather
			shoe.rotation = Vector3(PI / 2.0, side * 1.5, 0.0)
			shoe.position = Vector3(side, 0.055, 0.0)
			_shoes.add_child(shoe)
		add_child(_shoes)
		_shoes.position.z = style().depth
	if _shoes:
		_shoes.visible = on
