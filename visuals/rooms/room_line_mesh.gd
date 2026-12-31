class_name RoomLineMesh
extends RefCounted
## Duvardan duvara gerili ip ve ona dizilenler (assets/_build/lines.py). Modelin başlangıcı ipin üstüdür, ip X boyunca uzanır.

const THINGS: Dictionary[RoomSets.Line, Array] = {
	RoomSets.Line.GARMENTS: [&"shirt", &"socks", &"long_johns", &"teddy", &"drawers", &"nightcap", &"sheet"],
	RoomSets.Line.TOWELS: [&"towel", &"towel_long"],
	RoomSets.Line.PENNANTS: [&"pennant_star", &"pennant_crown", &"pennant_heart"],
	RoomSets.Line.SWEETS: [&"candy", &"cane", &"gingerbread", &"lolly", &"donut"],
	RoomSets.Line.NOTES: [&"note", &"notes", &"clef"],
	RoomSets.Line.BULBS: [&"bulb", &"bulb", &"bulb_star"],
}
## Yan yana ikisinin arası (m).
const GAPS: Dictionary[RoomSets.Line, float] = {
	RoomSets.Line.GARMENTS: 0.16, RoomSets.Line.TOWELS: 0.20, RoomSets.Line.PENNANTS: 0.04,
	RoomSets.Line.SWEETS: 0.24, RoomSets.Line.NOTES: 0.62, RoomSets.Line.BULBS: 0.26,
}
const ROPE := &"rope"
const END := &"end"
const PIECE := 0.5            # m, ip modelinin boyu
const IN_END := 0.15          # m, ipin ucunun takozun içinde kalan payı
const SAG := 0.022            # boyunun katı
const MOST_SAG := 0.24        # m
const FROM_END := 0.55        # m, ipin ucuyla ilk parça arası
const SIZE := 1.2
const SEED := 5

static func build(thing: StringName) -> Mesh:
	return LowPoly.model(StringName("decor/line_%s" % thing))

## İpler, uçları ve dizilenler: model -> yerleri.
static func lay(kind: RoomSets.Line, cords: Array) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	var random := RandomNumberGenerator.new()
	random.seed = SEED
	var turn := 0
	var faced: Dictionary[StringName, bool] = {}
	for cord: RoomLines.Cord in cords:
		var way := (cord.to - cord.from).normalized()
		var long := cord.from.distance_to(cord.to)
		var middle := cord.room.rect.get_center()
		if way.cross(Vector3.UP).dot(Vector3(middle.x, cord.from.y, middle.y) - cord.from) < 0.0:
			way = -way     # önleri odanın ortasına baksın
		var frame := Transform3D(Basis(way, Vector3.UP, way.cross(Vector3.UP)), cord.from if way.dot(cord.to - cord.from) > 0.0 else cord.to)
		_put(out, END, frame)
		_put(out, END, frame * Transform3D(Basis(Vector3.UP, PI), Vector3(long, 0, 0)))
		var parts := ceili((long - IN_END * 2.0) / PIECE)
		for i in parts:
			var a := _on_rope(lerpf(IN_END, long - IN_END, float(i) / parts), long)
			var b := _on_rope(lerpf(IN_END, long - IN_END, float(i + 1) / parts), long)
			var along := (b - a).normalized()
			_put(out, ROPE, frame * Transform3D(Basis((b - a) / PIECE, Vector3.BACK.cross(along), Vector3.BACK), a))
		var x := FROM_END
		while true:
			var thing: StringName = THINGS[kind][turn % THINGS[kind].size()]
			var box := build(thing).get_aabb()
			var wide := box.size.x * SIZE
			if x + wide > long - FROM_END:
				break
			# Aynısından ikincisi sırtını döner: ipin iki yanından da yüzler görünür.
			var turned: bool = faced.get(thing, false)
			faced[thing] = not turned
			var at := _on_rope(x + (box.end.x if turned else -box.position.x) * SIZE, long)
			_put(out, thing, frame * Transform3D(Basis(Vector3.UP, (PI if turned else 0.0) + random.randf_range(-0.10, 0.10)).scaled(Vector3.ONE * SIZE), at))
			x += wide + GAPS[kind] * random.randf_range(0.8, 1.3)
			turn += 1
	return out

static func _put(out: Dictionary[StringName, Array], thing: StringName, at: Transform3D) -> void:
	if not out.has(thing):
		out[thing] = [] as Array[Transform3D]
	out[thing].append(at)

static func _on_rope(x: float, long: float) -> Vector3:
	return Vector3(x, height(x, long), 0)

## İpin `x` metresindeki sarkması.
static func height(x: float, long: float) -> float:
	var t := x / long
	return -minf(long * SAG, MOST_SAG) * 4.0 * t * (1.0 - t)
