class_name FogMasks
extends Node3D
## Siste ıslak bezi olan hırsızın yüzüne bandanayı takar. Kimin taktığını etkileşim bilir (Interaction.wears_rag); burası
## yalnızca gösterir. Takan kendi gözünden görmez, aynada görür; şapkası gibi.

const MASK := preload("res://assets/props/cloth_mask.glb")   # başlangıç noktası baş kemiğidir
const TIE := 0.28                    # sn, yüze oturması
const UNTIE := 0.16                  # sn
const FACE := Transform3D(Basis(Vector3.RIGHT * 1.10, Vector3.UP, Vector3.BACK * 1.08), Vector3(0.0, 0.088, 0.004))   # burnun altından yakaya
const FROM := Vector3(0.0, -0.20, 0.12)   # m, takılırken geldiği yer: ağzın önü ve altı
const SMALL := 0.35
const MOUTH := Vector3(0.0, 0.05, 0.24)
const DROPS := 7
const WET := Color("9fd8ff")

var _hub: Interaction
var _worn: Dictionary[int, Node3D] = {}   # oyuncu -> yüzündeki bez

func _ready() -> void:
	var hubs := get_tree().root.find_children("*", "Interaction", true, false)
	_hub = hubs[0] if hubs else null
	set_process(_hub != null)

func _process(_delta: float) -> void:
	if not is_instance_valid(_hub):
		return
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		var peer_id: int = who.get(&"peer_id")
		show_on(who, peer_id, _hub.wears_rag(peer_id))

func show_on(who: Node3D, peer_id: int, wears: bool) -> void:
	var mask: Node3D = _worn.get(peer_id)
	if not is_instance_valid(mask):
		_worn.erase(peer_id)
		mask = null
	if wears and mask == null:
		mask = _tie(who)
		if mask:
			_worn[peer_id] = mask
	elif not wears and mask:
		_worn.erase(peer_id)
		_untie(mask)
	elif mask:
		_show_to_others(mask, who)

func mask_of(peer_id: int) -> Node3D:
	return _worn.get(peer_id)

func _tie(who: Node3D) -> Node3D:
	var view := WorldEffects.view_of(who)
	if view == null:
		return null
	var head := view.bone_socket(&"Head")
	var mask: Node3D = MASK.instantiate()
	for part: GeometryInstance3D in mask.find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	head.add_child(mask)
	_show_to_others(mask, who)
	var way := mask.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	way.tween_property(mask, ^"position", FACE.origin, TIE).from(FROM)
	way.tween_property(mask, ^"scale", FACE.basis.get_scale(), TIE).from(Vector3.ONE * SMALL)
	Particles.burst(self, head.global_transform * MOUTH, DROPS, 0.5, Particles.box_mesh(0.022), WET, 1.1, 7.0)
	return mask

func _untie(mask: Node3D) -> void:
	var way := mask.create_tween().set_parallel().set_ease(Tween.EASE_IN)
	way.tween_property(mask, ^"position", FROM, UNTIE)
	way.tween_property(mask, ^"scale", Vector3.ONE * SMALL, UNTIE)
	way.chain().tween_callback(mask.queue_free)

## Bez takanın kendi kamerasının önünü kapatmaz.
func _show_to_others(mask: Node3D, who: Node3D) -> void:
	var camera := get_viewport().get_camera_3d()
	var view := WorldEffects.view_of(who) as ThiefView
	var mine := view != null and camera != null and who.is_ancestor_of(camera) and not view.seen_from_outside(camera)
	for part: GeometryInstance3D in mask.find_children("*", "GeometryInstance3D", true, false):
		part.layers = ThiefView.REFLECTED if mine else 1
