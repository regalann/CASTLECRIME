class_name DistantCastle
extends Node3D
## Uzaktan bakılan şato: dış duvarları, ışıkları yanan pencereleri ve kuleleri. Odaları yoktur.
## Yerleri plandadır; kamyonetin çıktığı duvarı `BrokenWall` örer.

const INSIDE := 0.35       # m, pencere ışığı duvarın bu kadar içindedir
const GLOW := Vector2(3.4, 2.7)

## Kamyonetin çıktığı duvarın iki ucu (x) ve yeri (z).
var gap_from := 0.0
var gap_to := 0.0
var gap_z := 0.0

func setup(layout: LevelLayout, theme: CastleTheme, van_x: float) -> void:
	var stone := CastlePaint.material(theme, TowerMesh.atlas())
	var walls: Dictionary[StringName, Array] = {}
	var glows: Array[Transform3D] = []
	var south := 0
	for key in layout.edges:
		if key.y == 0 and layout.edges[key] == LevelLayout.Edge.WALL:
			south = maxi(south, key.z)
	gap_z = south * LevelLayout.CELL
	gap_from = INF
	gap_to = -INF
	for key in layout.edges:
		if key.x < 0:
			continue
		var rooms := layout.edge_rooms(key)
		var outside: Array[bool] = [CastleWalls.is_outdoors(rooms[0]), CastleWalls.is_outdoors(rooms[1])]
		if not outside[0] and not outside[1]:
			continue
		var at := layout.edge_position(key)
		if key.x == 0 and key.y == 0 and key.z == south and absf(at.x - van_x) < LevelLayout.CELL * 0.75:
			gap_from = minf(gap_from, at.x - LevelLayout.CELL / 2.0)
			gap_to = maxf(gap_to, at.x + LevelLayout.CELL / 2.0)
			continue
		var model := layout.edge_model(key)
		if model.is_empty() or layout.edges[key] == LevelLayout.Edge.RAIL:
			continue
		walls.get_or_add(model, []).append(Transform3D(Basis(Vector3.UP, PI / 2.0 * key.y), at))
		if outside[0] != outside[1]:
			var inward := CastleWalls.facing(layout, key, 0 if not outside[0] else 1)
			glows.append(inward.translated_local(Vector3(0.0, 1.75, INSIDE)))
	for model: StringName in walls:
		var spots: Array[Transform3D] = []
		spots.assign(walls[model])
		add_child(LowPoly.many(mesh_in(LevelKit.create(model)), spots, stone, [], true))
	var pane := QuadMesh.new()
	pane.size = GLOW
	var light := StandardMaterial3D.new()
	light.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	light.albedo_color = theme.flame.lerp(theme.alarm, 0.25) * 1.5
	light.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(LowPoly.many(pane, glows, light))
	# Avlunun ışığı: duvardaki delik karanlıkta parlak durur.
	var yard := OmniLight3D.new()
	yard.light_color = theme.flame
	yard.light_energy = 3.0
	yard.omni_range = 13.0
	yard.position = Vector3(van_x + 1.5, 3.0, gap_z - 6.0)
	add_child(yard)
	var skyline := CastleSkyline.new()
	add_child(skyline)
	skyline.setup(layout, theme)
	skyline.alarm = 1.0

## O günün şatosunun planı; sahnesi oyuna konmadan okunur.
static func plan_of(day: int) -> LevelLayout:
	var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	var plan: LevelLayout = castle.layout_script.new()
	castle.free()
	return plan

## Tek parça modelin mesh'i; verilen düğüm silinir.
static func mesh_in(model: Node3D) -> Mesh:
	var mesh := (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	return mesh
