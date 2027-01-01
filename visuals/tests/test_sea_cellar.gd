extends TestCase
## Korsan şatosunun denizin bastığı mahzeni: su çizgisi, geride kalan birikintiler, duvar dibindeki mercanlar.

const VISUALS := preload("res://visuals/visuals.tscn")
const DAY := 6

var _castle: Level
var _atmosphere: CastleAtmosphere

func before_each() -> void:
	_castle = (load(CastleList.scene_for_day(DAY)) as PackedScene).instantiate()
	_castle.day = DAY
	add_child(_castle)

func _dress() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	_atmosphere = visuals.get_node(^"Atmosphere")
	_atmosphere.dress(_castle, DAY)

func _tide(paint: ShaderMaterial) -> Vector4:
	return paint.get_shader_parameter(TideMarks.PARAMETER)

## Bütün mahzen katı sulanır, başka hiçbir şatoda böyle oda yoktur.
func test_the_tide_floods_the_whole_cellar_floor() -> void:
	for room in _castle.layout.rooms:
		equal("%s odası" % room.id, room in Puddles.flooded(_castle.layout), room.level < 0)

## Su çizgisi suyun gerçekten çıktığı yerdedir; ışığı tavana varır, üst katın zeminine taşmaz.
func test_the_water_line_is_where_the_water_reaches() -> void:
	_dress()
	var water := _atmosphere.zones.waters[0]
	var paints := TideMarks.paints(_castle)
	check("duvar, döşeme ve tavan boyaları bulunamadı: %d" % paints.size(), paints.size() >= 3)
	var cellar := _castle.layout.room_by_id(&"cellar")
	for paint in paints:
		near("su çizgisi", _tide(paint).y, water.floor_y + CastleTuning.TIDE_DEPTH)
		equal("kuruyken su var sayılıyor", _tide(paint).w, 0.0)
	var top := _tide(paints[0]).y + TideMarks.REACH
	check("suyun ışığı tavana varmıyor: %.2f" % top, top > cellar.floor_y() + LevelLayout.CEILING + 0.05)
	check("suyun ışığı üst kata taşıyor: %.2f" % top, top < -0.05)
	EventBus.castle_cycle_changed.emit(&"tide", true)
	await frames(roundi(TideWater.RISE_TIME * 60.0) + 10)
	for paint in paints:
		equal("su yükseldi, taş bilmiyor", _tide(paint).w, 1.0)
		near("suyun yeri", _tide(paint).z, water.global_position.y)

## Birikintiler kuru odanın ortasındadır: duvara, eşyaya, merdivene, ganimete, mercana ve yere serilene değmez.
func test_puddles_stay_behind_when_the_tide_leaves() -> void:
	var layout := _castle.layout
	var theme := CastleThemes.for_day(DAY)
	var puddles := Puddles.new()
	add_child(puddles)
	puddles.setup(layout, theme)
	check("birikinti az: %d" % puddles._spots.size(), puddles._spots.size() >= 16)
	var heaps := RoomHeaps.places(layout, theme)
	check("mercan yığını az: %d" % heaps[RoomSets.Heap.CORAL].size(), heaps[RoomSets.Heap.CORAL].size() >= 8)
	var laid := FloorWorks.boxes(FloorWorks.places(layout, heaps))
	for spot in puddles._spots:
		var room := layout.room_by_id(layout.room_at(spot.origin + Vector3.UP * 0.3))
		check("birikinti mahzende değil: %s" % spot.origin, room != null and room.level < 0)
		var covers := spot * AABB(Vector3(-0.5, 0.0, -0.5), Vector3(1.0, 0.2, 1.0))
		for piece in layout.pieces:
			check("birikinti %s ile iç içe" % piece.model, not piece.box().intersects(covers))
		for heap: Transform3D in heaps[RoomSets.Heap.CORAL]:
			check("birikinti mercanın altında: %s" % spot.origin, not (heap * RoomHeapMesh.BOX).intersects(covers))
		check("birikinti yere serilinin üstünde: %s" % spot.origin, not laid.any(covers.intersects))
		check("birikintinin ortası kuru", puddles.is_wet(spot.origin))

## Birikintiye basan mahzende ıslak iz bırakır.
func test_a_puddle_wets_the_feet_indoors() -> void:
	var prints := Footprints.new()
	prints.puddles = Puddles.new()
	for part: Node3D in [prints.puddles, prints]:
		add_child(part)
		part.call(&"setup", _castle.layout, CastleThemes.for_day(DAY))
	var view := Node3D.new()
	add_child(view)
	prints._coats[view] = Color.TRANSPARENT
	prints._on_foot_down(0, prints.puddles._spots[0].origin, view, view)
	equal("ayak kuru kaldı", prints._coats[view], Footprints.WET)
