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
const THICK := 0.12     # m, açık kanadın iki yanında tuttuğu yer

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

## Açık duran kanatların kapladığı yerler. Duvara asılan oraya konmaz.
static func when_open(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for o in layout.openings:
		out.append_array(swing(o))
	return out

## Bir kapınınki.
static func swing(o: LevelLayout.Opening) -> Array[AABB]:
	var out: Array[AABB] = []
	for leaf in leaves(o):
		out.append((leaf * AABB(Vector3.ZERO, Vector3(0.0, 1.0, 1.0))).grow(THICK))
	return out

## Kutu bir kanadın yolunda mı? Kanat menteşesinin çevresinde çeyrek daire çizer, sonunda yana dayanıp kalır.
## Yere konan ve tavandan sarkan oraya konmaz.
static func sweeps(layout: LevelLayout, box: AABB) -> bool:
	for o in layout.openings:
		if not AABB(o.pos, Vector3.ZERO).grow(o.size().length() + THICK).intersects(box):
			continue
		if swing(o).any(box.intersects):
			return true
		for leaf in leaves(o):
			var field := leaf * AABB(Vector3.ZERO, Vector3.ONE)
			field.size.y += THICK   # kanat açıklıktan biraz uzundur
			if not field.intersects(box):
				continue
			var crossed := field.intersection(box)
			var nearest := leaf.origin.clamp(crossed.position, crossed.end)
			if Vector2(nearest.x - leaf.origin.x, nearest.z - leaf.origin.z).length() < leaf.basis.x.length():
				return true
	return false

## Kapının kanatları: başı menteşe, x'i kapalı, z'si açık kanadın ucuna varır, y'si boyudur. Kanat kapının +Z yanına, tam
## yana döner; boy kapısının ölçüsü önde durduğu için onunki arkaya.
static func leaves(o: LevelLayout.Opening) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if o.edge not in [LevelLayout.Edge.DOOR, LevelLayout.Edge.WIDE, LevelLayout.Edge.CELL]:
		return out
	var gate := o.lock == GateFrame.LOCK
	var two := gate or o.edge == LevelLayout.Edge.WIDE
	var long := o.size().x / (2.0 if two else 1.0)
	var at := Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw)), o.pos)
	for side: float in ([-1.0, 1.0] if two else [-1.0]):
		var hinge := Vector3(o.size().x / 2.0 * side, 0.0, 0.0)
		out.append(at * Transform3D(Basis(Vector3(-side * long, 0, 0), Vector3(0, o.size().y, 0), Vector3(0, 0, -long if gate else long)), hinge))
	return out
