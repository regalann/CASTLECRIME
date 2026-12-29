class_name CellDoodles
extends Node3D
## Zindanın duvarlarında önceki tutsaklardan kalan tebeşir karalamaları: üstü çizilmiş şato işareti, çentikler, kaçış
## planı, sahibin karikatürü. Çıkıntılı taşların üstüne iz olarak düşerler, çarpışmaları yoktur.

const WALLS: Array[StringName] = [&"wall", &"wall_arched", &"wall_cracked"]
const DRAWINGS: Array[Texture2D] = [
	preload("doodles/tally.svg"), preload("doodles/owner.svg"), preload("doodles/size_trade.svg"), preload("doodles/friend.svg"),
	preload("doodles/game.svg"), preload("doodles/escape.svg"), preload("doodles/loot.svg"),
]
const CROSS := preload("doodles/cross.svg")
const CHALKS: Array[Color] = [Color("f6f2e6"), Color("ffe08c"), Color("a6dcff"), Color("ffb4c4")]
const RED := Color("ff6656")
const SIZE := 1.3           # m
const HEIGHT := 1.5         # m, ortasının yerden yüksekliği
const ASIDE := 0.78         # m, aynı duvardaki iki resmin duvarın ortasına uzaklığı
const OFF_WALL := 0.33      # m, sıvanın ve çıkıntılı taşların yüzü duvarın ortasından bunun iki yanındadır
const DEEP := 0.6           # m
const TILT := 0.12          # rad

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots := places(layout)
	var first := absi(hash(theme.id))
	for i in spots.size():
		if i == 0:
			add_child(mark(spots[i], load("res://visuals/materials/emblems/%s.svg" % theme.emblem), CHALKS[0]))
			add_child(mark(spots[i], CROSS, RED))
		else:
			add_child(mark(spots[i], DRAWINGS[(first + i) % DRAWINGS.size()], CHALKS[(first / 7 + i) % CHALKS.size()]))

## Resimlerin ortası; +Y'si duvardan odaya, +Z'si aşağı bakar. Önünde boylu mobilya olan yere çizilmez.
static func places(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for cell in layout.points.filter(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.CELL):
		var room := layout.room_by_id(cell.room)
		for face in CastleWalls.faces(layout):
			if face.front != room or face.model not in WALLS:
				continue
			for side: float in [-1.0, 1.0]:
				var tilt := TILT * (float(absi(hash([face.key, side])) % 100) / 50.0 - 1.0)
				var spot := face.at * on_wall(ASIDE * side, tilt)
				var needed := spot * AABB(Vector3(-SIZE, -DEEP, -SIZE) / 2.0, Vector3(SIZE, DEEP, SIZE))
				if not layout.pieces.any(func(p: LevelLayout.Piece) -> bool: return p.box().intersects(needed)):
					out.append(spot)
	return out

## Resmin, +Z'si odaya bakan duvara göre yeri: ortasından `aside` metre yanda, `tilt` radyan eğik.
static func on_wall(aside: float, tilt: float) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(aside, HEIGHT, OFF_WALL))

static func mark(spot: Transform3D, drawing: Texture2D, color: Color) -> Decal:
	var chalk := Decal.new()
	chalk.size = Vector3(SIZE, DEEP, SIZE)
	chalk.texture_albedo = drawing
	chalk.modulate = color
	chalk.normal_fade = 0.3
	chalk.distance_fade_enabled = true
	chalk.distance_fade_begin = 14.0
	chalk.distance_fade_length = 4.0
	chalk.transform = spot
	return chalk
