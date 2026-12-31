class_name Centerpieces
extends Node3D
## Odanın ortasında tavana asılı tek büyük parça: kutup müzesinde balina iskeleti, oyuncak müzesinde zeplin,
## gözlemevinde dönen gezegenler. Çarpışmaları yoktur; altlarından uzamamış oyuncu geçer, başı değen dev sallar.

const BEAM := CeilingHangings.BEAM
const STEP := 0.5              # m
const OFF_CENTER := 5.0        # m
const SPARE := 0.25            # m
const TURN := 0.12             # rad/sn, gezegenler
const TALL := 1.7              # iki katlı odada parçanın büyüklüğü

var _paint := ShaderMaterial.new()
var _planets: Array[MultiMeshInstance3D] = []

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_paint.shader = preload("../ambience/hanging.gdshader")
	WallPegsMesh.dye(_paint, theme)
	for room in layout.rooms:
		var kind := RoomSets.big_of(room, theme)
		if kind == RoomSets.Big.NONE:
			continue
		var mesh := CenterpieceMesh.build(kind)
		LowPoly.wear(_paint, mesh)
		_paint.set_shader_parameter(&"dyes", kind == RoomSets.Big.AIRSHIP)  # kızıl gezegen kızıl kalsın
		var spot := place(layout, room, CenterpieceMesh.reach(kind, mesh))
		if spot.origin == Vector3.INF:
			continue
		var node := FlyerMesh.swarm(self, mesh, 1)
		node.multimesh.set_instance_transform(0, spot)
		node.multimesh.set_instance_color(0, Color.WHITE)
		node.multimesh.set_instance_custom_data(0, Color(0.2, 0.5, 0.8, 0.0))
		node.extra_cull_margin = 1.0
		node.material_override = _paint
		if kind == RoomSets.Big.PLANETS:
			_planets.append(node)

func _process(delta: float) -> void:
	_paint.set_shader_parameter(&"players", CeilingHangings.heads(get_tree()))
	for node in _planets:
		var spot := node.multimesh.get_instance_transform(0)
		node.multimesh.set_instance_transform(0, spot.rotated_local(Vector3.UP, delta * TURN))

## Odanın ortasına en yakın boş yer; boyu odanın uzun kenarı boyunca. Sığmazsa başlangıcı INF.
static func place(layout: LevelLayout, room: LevelLayout.Room, box: AABB) -> Transform3D:
	var best := Transform3D(Basis.IDENTITY, Vector3.INF)
	var full := CeilingHangings.taken(layout)
	var middle := room.rect.get_center()
	var near := INF
	for turn: float in ([0.0, PI / 2.0] if room.rect.size.x >= room.rect.size.y else [PI / 2.0, 0.0]):
		for x in range(-10, 11):
			for z in range(-10, 11):
				var off := Vector2(x, z) * STEP
				if off.length() > OFF_CENTER or off.length() >= near:
					continue
				var size := 1.0 if room.voids.is_empty() else TALL
				var at := Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * size), Vector3(middle.x + off.x, room.floor_y() + room.height - BEAM, middle.y + off.y))
				var reach := (at * box).grow(SPARE)
				if _has_ceiling(layout, room, Rect2(reach.position.x, reach.position.z, reach.size.x, reach.size.z)) and not full.any(reach.intersects):
					best = at
					near = off.length()
		if near < INF:
			return best
	return best

## Dikdörtgenin üstü bütünüyle odanın kendi tavanı mı? İki katlı odada tavan, boşluğun üstündekidir.
static func _has_ceiling(layout: LevelLayout, room: LevelLayout.Room, flat: Rect2) -> bool:
	if room.voids.is_empty():
		return FloorRugs.is_floor(layout, room, flat)
	var top := room.level + roundi(room.height / LevelLayout.STOREY) - 1
	for x in range(floori(flat.position.x / LevelLayout.CELL), ceili(flat.end.x / LevelLayout.CELL)):
		for z in range(floori(flat.position.y / LevelLayout.CELL), ceili(flat.end.y / LevelLayout.CELL)):
			if not room.voids.has(Vector3i(top, x, z)):
				return false
	return true
