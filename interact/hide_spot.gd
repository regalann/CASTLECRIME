class_name HideSpot
extends Interactable
## Oyuncunun içine girdiği yer: sandık, yatak altı, dolap, perde.

## Tür başına ölçüler (m). depth: ortasından ön yüzüne; eye: içerideki göz yüksekliği, en çok;
## top: üstünden de uzanılabilen alçak yerlerin üst yüzü, 0 ise yalnızca önden girilir.
const STYLES: Dictionary[StringName, Dictionary] = {
	&"chest": { "depth": 0.45, "eye": 0.62, "aim": 0.5, "top": 1.05 },
	&"bed": { "depth": 1.2, "eye": 0.30, "aim": 0.4, "top": 0.9 },
	&"wardrobe": { "depth": 0.42, "eye": 1.75, "aim": 1.2, "top": 0.0 },
	&"curtain": { "depth": 0.18, "eye": 2.6, "aim": 1.3, "top": 0.0 },
}
## Hareketli parça -> [özellik, kapalı, aralık]. Aralık: içeride biri varken.
const PARTS: Dictionary[String, Array] = {
	"wardrobe_door_left": ["rotation:y", 0.0, -0.22],
	"wardrobe_door_right": ["rotation:y", 0.0, 0.22],
	"chest_lid": ["rotation:x", 0.0, -0.18],
}
const SWING := 1.3   # girip çıkarken kapaklar bu kadar açılır (radyan)

var tag: StringName
var spot_id := 0
var max_height := INF
var occupant := 0
var marker: LevelMarker

var _shoes: Node3D

func setup(from: LevelMarker) -> void:
	marker = from
	tag = from.tag
	spot_id = from.id
	max_height = from.max_height

func style() -> Dictionary:
	return STYLES.get(tag, STYLES[&"wardrobe"])

## Saklananın durduğu yer: ön yüzün hemen arkası, dışarıyı görebilsin.
func inside_position() -> Vector3:
	return global_transform * Vector3(0.0, 0.0, style().depth as float)

## Dışarı bakan gövdenin dönüşü. Noktanın +Z yönü çıkıştır, gövde -Z'ye bakar.
func facing() -> float:
	return global_rotation.y + PI

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var subject := StringName("HIDE_" + String(tag).to_upper())
	if occupant == body.peer_id:
		var out := InteractOffer.new(InteractOffer.LEAVE_HIDE, subject)
		out.anywhere = true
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
		return o.block(InteractOffer.OCCUPIED)
	if body.height > max_height + 0.001:
		return o.block(InteractOffer.TOO_TALL, max_height)
	return o

func perform(peer_id: int) -> void:
	if occupant == peer_id:
		hub.hiding.leave(peer_id)
	else:
		hub.hiding.enter(peer_id, self)

## Kapaklar açılır, sonra kapanır; içeride biri varsa aralık kalır.
func set_occupant(peer_id: int, sudden := false) -> void:
	occupant = peer_id
	for part: String in PARTS:
		var node := marker.find_child(part, true, false) if is_instance_valid(marker) else null
		if node == null:
			continue
		var rule: Array = PARTS[part]
		var rest: float = rule[1] if peer_id == 0 else rule[2]
		if sudden or not is_inside_tree():
			node.set_indexed(NodePath(rule[0]), rest)
			continue
		var tween := create_tween()
		tween.tween_property(node, NodePath(rule[0]), signf(rule[2]) * SWING, 0.16)
		tween.tween_property(node, NodePath(rule[0]), rest, 0.28)
	if tag == &"curtain":
		_show_shoes(peer_id != 0)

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
