class_name DoorLeaf
extends Object
## Oda kapısının kanadı her şatoda ayrıdır (`CastleTheme.door`): ahır kapısı, dişlili kasa kapısı, kapitone kadife...
## Modelleri assets/_build/room_doors.py çizer. Teması kapı söylemiyorsa bölümün düz tahta kanadı kalır.
##
## Kapının kanadı geçişin net açıklığı kadardır, duvarın boşluğu ondan 10 cm geniştir: yandan bakınca aradaki yarıktan
## arka oda görünürdü. Kanat burada boşluğu dolduracak kadar büyütülür. Çarpışma kutusuna dokunulmaz.

const MODEL := "res://assets/structure/wall_doorway.glb"
const WIDE := "_wide"   # çift kapının kanadı
const GAP := 0.05       # m, duvarın yanında kalan aralık
## Çift kapı köşedeki duvarın ve çerçevesinin dibine açılır; kanadı onlardan bu kadar uzak durur ki içinden taş, direk çıkmasın.
const CLEAR := 0.08     # m

static func fit(door: Door, theme: CastleTheme = null, skin: Material = null) -> void:
	var hinges := door.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"side"))
	var double := hinges.size() == 2
	for hinge: Node3D in hinges:
		for leaf: MeshInstance3D in hinge.find_children("*", "MeshInstance3D", false, false):
			if not leaf.mesh.resource_path.begins_with(MODEL):
				continue
			var side: float = hinge.get_meta(&"side")
			if theme and theme.door != &"":
				_dress(leaf, side, LowPoly.model(part(theme, double)), skin)
			else:
				_stretch(leaf, side, door.opening.x / 2.0 + GAP if double else door.opening.x + GAP * 2.0)
				if not double:
					leaf.scale.y = 1.0   # modelin kemerine kendi boyuyla oturur
			if double:
				leaf.position.z = -CLEAR

static func part(theme: CastleTheme, double: bool) -> StringName:
	return StringName("decor/door_%s%s" % [theme.door, WIDE if double else ""])

## Düz kanadı eninden uzatır; çift kanat ortada buluşur, orada aralık yoktur.
static func _stretch(leaf: MeshInstance3D, side: float, wide: float) -> void:
	var box := leaf.mesh.get_aabb()
	leaf.scale.x = wide / box.size.x * side
	leaf.position.x = -GAP * side - box.position.x * leaf.scale.x

## Şatonun kendi kanadı tam ölçüsünde çizilmiştir, menteşesi x = 0'dadır; öbür kanat aynı modelin arkasını döner.
static func _dress(leaf: MeshInstance3D, side: float, mesh: Mesh, skin: Material) -> void:
	for surface in leaf.mesh.get_surface_count():
		leaf.set_surface_override_material(surface, null)
	leaf.mesh = mesh
	leaf.material_override = skin
	leaf.transform = Transform3D(Basis(Vector3.UP, 0.0 if side > 0.0 else PI), Vector3(-GAP * side, 0.0, 0.0))
	leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## Açık duran kanatların kapladığı yerler: kanat kapının +Z yanına, tam yana döner. Duvara asılan oraya konmaz.
static func when_open(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for o in layout.openings:
		out.append_array(swing(o))
	return out

## Bir kapınınki.
static func swing(o: LevelLayout.Opening) -> Array[AABB]:
	var out: Array[AABB] = []
	if o.edge not in [LevelLayout.Edge.DOOR, LevelLayout.Edge.WIDE, LevelLayout.Edge.CELL]:
		return out
	var double := o.edge == LevelLayout.Edge.WIDE
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw)), o.pos)
	for side: float in ([-1.0, 1.0] if double else [-1.0]):
		var foot := Vector3(o.size().x / 2.0 * side, 0.0, 0.0)
		var tip := foot + Vector3(0.0, o.size().y, o.size().x / (2.0 if double else 1.0))
		out.append((at * AABB(foot, Vector3.ZERO).expand(tip)).grow(0.12))
	return out
