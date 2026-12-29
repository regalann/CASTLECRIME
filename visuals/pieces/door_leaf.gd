class_name DoorLeaf
extends Object
## Kapının kanadı geçişin net açıklığı kadardır, duvarın boşluğu ondan 10 cm geniştir: yandan bakınca aradaki yarıktan
## arka oda görünürdü. Kanat burada boşluğu dolduracak kadar büyütülür. Çarpışma kutusuna dokunulmaz.

const MODEL := "res://assets/structure/wall_doorway.glb"
const GAP := 0.05       # m, duvarın yanında kalan aralık
## Çift kapı köşedeki duvarın dibine açılır; kanadı ondan bu kadar uzak durur ki duvarın taşları içinden çıkmasın.
const CLEAR := 0.04     # m

static func fit(door: Door) -> void:
	var hinges := door.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"side"))
	for hinge: Node3D in hinges:
		for leaf: MeshInstance3D in hinge.find_children("*", "MeshInstance3D", false, false):
			if not leaf.mesh.resource_path.begins_with(MODEL):
				continue
			var side: float = hinge.get_meta(&"side")
			var box := leaf.mesh.get_aabb()
			# Çift kanat ortada buluşur, orada aralık yoktur; tek kanat modelin kemerine kendi boyuyla oturur.
			var wide := door.opening.x / 2.0 + GAP if hinges.size() == 2 else door.opening.x + GAP * 2.0
			leaf.scale.x = wide / box.size.x * side
			leaf.position.x = -GAP * side - box.position.x * leaf.scale.x
			if hinges.size() == 1:
				leaf.scale.y = 1.0
			else:
				leaf.position.z = -CLEAR

## Açık duran kanatların kapladığı yerler: kanat kapının +Z yanına, tam yana döner. Duvara asılan oraya konmaz.
static func when_open(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for o in layout.openings:
		if o.edge not in [LevelLayout.Edge.DOOR, LevelLayout.Edge.WIDE, LevelLayout.Edge.CELL]:
			continue
		var double := o.edge == LevelLayout.Edge.WIDE
		var at := Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw)), o.pos)
		for side: float in ([-1.0, 1.0] if double else [-1.0]):
			var foot := Vector3(o.size().x / 2.0 * side, 0.0, 0.0)
			var tip := foot + Vector3(0.0, o.size().y, o.size().x / (2.0 if double else 1.0))
			out.append((at * AABB(foot, Vector3.ZERO).expand(tip)).grow(0.12))
	return out
