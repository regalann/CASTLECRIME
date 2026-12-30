class_name CaseFrame
extends RefCounted
## Vitrinin camı tutan tepsisi ve çerçevesi, kaidenin tablasına oturur. Kaideyi seviye, camı etkileşim masası koyar;
## cam kırılınca bu yerinde kalır.

const MODEL := "res://assets/obstacles/glass_case%s.glb"
const PART := "glass_frame"
const PANE := Vector3(0.76, 0.80, 0.76)   # m, modelin camı; interact/glass_case.gd

## `case`: vitrinin noktası; camın tabanındadır. Cam, içindeki eşya sayısı kadar uzundur.
static func glass_size(case: Node3D) -> Vector3:
	var loot: Array = case.get(&"settings").get("loot", [])
	return Vector3(0.3 + 0.5 * maxi(loot.size(), 1), PANE.y, PANE.z)

static func stand(parent: Node3D, case: Node3D, icy: bool) -> void:
	var whole := (load(MODEL % ("_ice" if icy else "")) as PackedScene).instantiate()
	var frame: MeshInstance3D = whole.find_child(PART, true, false)
	frame.get_parent().remove_child(frame)
	frame.owner = null
	whole.free()
	parent.add_child(frame)
	frame.global_transform = case.global_transform.scaled_local(Vector3(glass_size(case).x / PANE.x, 1.0, 1.0))
