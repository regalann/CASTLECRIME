class_name DistantCastle
extends Node3D
## Uzaktan bakılan şato: dış duvarları, ışıkları yanan pencereleri ve kuleleri. Odaları yoktur.
## Yerleri plandadır; kamyonetin çıktığı duvarı `BrokenWall` örer.

const INSIDE := 0.35       # m, pencere ışığı duvarın bu kadar içindedir
const GLOW := Vector2(3.4, 2.7)
const DRESSED := 19.0      # m, kamyonetin yolunun iki yanında duvarın bu kadarı süslüdür: kamera yalnız orayı yakından görür
const TORCH := Vector3(0.08, LevelLayout.TORCH_HEIGHT, 0.30)   # m, deliğin kenarından yana ve duvarın ortasından

## Kamyonetin çıktığı duvarın iki ucu (x) ve yeri (z).
var gap_from := 0.0
var gap_to := 0.0
var gap_z := 0.0
var flags: Array[Transform3D] = []
var torches: Array[Transform3D] = []

func setup(layout: LevelLayout, theme: CastleTheme, van_x: float) -> void:
	var stone := RoomWalls.outer(theme, TowerMesh.atlas())
	var front: Dictionary[float, StringName] = {}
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
		if key.x == 0 and key.y == 0 and key.z == south and absf(at.x - van_x) < DRESSED:
			front[at.x] = String(model).get_file()
		if outside[0] != outside[1]:
			var inward := CastleWalls.facing(layout, key, 0 if not outside[0] else 1)
			glows.append(inward.translated_local(Vector3(0.0, 1.75, INSIDE)))
	for model: StringName in walls:
		var spots: Array[Transform3D] = []
		spots.assign(walls[model])
		add_child(LowPoly.many(painted(mesh_in(LevelKit.create(model)), stone), spots, null, [], true))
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
	_dress(theme, front, van_x)
	var skyline := CastleSkyline.new()
	add_child(skyline)
	skyline.setup(layout, theme)
	skyline.alarm = 1.0

## Yola bakan duvar: deliğin iki yanında meşale, düz duvarlarda sırayla flama ve sarmaşık, karda saçaktan sarkan buz.
func _dress(theme: CastleTheme, front: Dictionary[float, StringName], van_x: float) -> void:
	var ivy: Array[Transform3D] = []
	var ice: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		var line := front.keys().filter(func(x: float) -> bool: return (x - van_x) * side > 0.0)
		line.sort_custom(func(a: float, b: float) -> bool: return absf(a - van_x) < absf(b - van_x))
		var plain := 0
		for x: float in line:
			var foot := Transform3D(Basis.IDENTITY, Vector3(x, 0.0, gap_z))
			ice.append_array(WallHangings.eave(foot))
			if front[x] not in WallHangings.BANNER_WALLS:
				continue
			plain += 1
			if plain % 2:
				flags.append(foot.translated_local(Vector3(0.0, 0.0, WallHangings.OFF_WALL)))
			elif front[x] == &"wall":
				ivy.append(foot)
	if flags:
		add_child(WallHangings.banners(theme, flags))
	if theme.cold:
		add_child(WallHangings.icicles(ice))
	elif ivy:
		add_child(LowPoly.many(YardWalls.ivy(theme, YardWalls.SEED), ivy))
	var lights := CastleLights.new()
	add_child(lights)
	lights.use_theme(theme)
	lights.shadow_count = 0   # kamyonetin tekerleği döndükçe iki alevin gölgesi de baştan çizilirdi, film iki kat ağırlaşıyordu
	for x: float in [gap_from - TORCH.x, gap_to + TORCH.x]:
		var spot := Transform3D(Basis.IDENTITY, Vector3(x, TORCH.y, gap_z + TORCH.z))
		torches.append(spot)
		var torch := LevelKit.create(&"props/torch_mounted")
		torch.transform = spot
		add_child(torch)
		lights.add_lamp(&"torch", spot.translated_local(Vector3(0.0, 0.5, 0.35)))
	PieceLooks.light(self, theme)

## Taşı şatonun taşıyla boyar; pencerenin demiri gibi kendi resmi olan parçalar kendi boyasıyla kalır.
static func painted(mesh: Mesh, stone: Material) -> Mesh:
	var out: ArrayMesh = mesh.duplicate()
	for i in out.get_surface_count():
		if out.surface_get_material(i).resource_name not in CastlePaint.KEEP:
			out.surface_set_material(i, stone)
	return out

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
