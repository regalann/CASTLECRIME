class_name TableRunners
extends Node3D
## Çıplak masalara şatonun renginde örtü: boyunca serilir, iki ucundan sarkar. Beş milimetre kalınlığındadır;
## üstüne konan eşya içine girmiş gibi durmaz. Çarpışması yoktur.

const TABLES: Array[StringName] = [&"table_long", &"table_medium", &"table_medium_long", &"table_rustic_medium", &"table_low"]
const THICK := 0.005
const WIDTH := 0.46           # masanın enine oranı
const DROP := 0.24            # m, uçlarından sarkan
const OFF_EDGE := 0.012       # m, sarkan ucun masanın kenarından açıklığı
const TASSEL := 0.055
const DIAMONDS := 0.62        # m, baklavaların arası

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var spots: Dictionary[StringName, Array] = {}
	for p in layout.pieces:
		var model := StringName(String(p.model).get_file())
		if model in TABLES:
			if not spots.has(p.model):
				spots[p.model] = []
			spots[p.model].append(p.transform())
	for model: StringName in spots:
		var at: Array[Transform3D] = []
		at.assign(spots[model])
		for own in LowPoly.many_by_room(layout, build(LevelKit.bounds(model), theme), at):
			add_child(own)

## Masanın kutusuna göre örtü; masanın kendi eksenlerinde.
static func build(table: AABB, theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var cloth := WallPegsMesh.soft(theme.cloth)
	var long := maxf(table.size.x, table.size.z) / 2.0 + OFF_EDGE
	var wide := minf(table.size.x, table.size.z) * WIDTH / 2.0
	var turn := Basis.IDENTITY if table.size.x >= table.size.z else Basis(Vector3.UP, PI / 2.0)
	var top := Transform3D(turn, table.get_center() * Vector3(1, 0, 1) + Vector3.UP * table.end.y)
	pen.place = top
	_sheet(pen, Vector2(long, wide), cloth, theme.thread)
	var count := maxi(roundi(long * 2.0 / DIAMONDS), 1)
	for i in count:
		var x := (i - (count - 1) / 2.0) * DIAMONDS
		pen.slab(PackedVector2Array([Vector2(x - 0.12, 0), Vector2(x, -wide * 0.42), Vector2(x + 0.12, 0), Vector2(x, wide * 0.42)]), THICK, THICK + 0.001, theme.thread)
		pen.slab(PackedVector2Array([Vector2(x - 0.07, 0), Vector2(x, -wide * 0.24), Vector2(x + 0.07, 0), Vector2(x, wide * 0.24)]), THICK + 0.001, THICK + 0.002, cloth)
	for side: float in [-1.0, 1.0]:
		# Sarkan uç: aynı kumaş, masanın kenarında aşağı döner.
		pen.place = top * Transform3D(Basis(Vector3.BACK, -side * PI / 2.0), Vector3(side * long, THICK, 0)).translated_local(Vector3(side * DROP / 2.0, -THICK, 0))
		_sheet(pen, Vector2(DROP / 2.0, wide), cloth.darkened(0.12), theme.thread)
		pen.strip(Vector2(side * (DROP / 2.0 - 0.045), -wide + 0.035), Vector2(side * (DROP / 2.0 - 0.045), wide - 0.035), 0.022, THICK, THICK + 0.001, theme.thread)
		for k in 9:
			var z := lerpf(-wide + 0.02, wide - 0.02, k / 8.0)
			pen.strip(Vector2(side * DROP / 2.0, z), Vector2(side * (DROP / 2.0 + TASSEL), z), 0.016, 0.0, THICK, theme.thread)
	return pen.commit()

## Kenarına şerit dikilmiş kumaş. `half`: yarı boyu ve yarı eni.
static func _sheet(pen: LowPoly, half: Vector2, cloth: Color, thread: Color) -> void:
	pen.slab(PackedVector2Array([-half, Vector2(half.x, -half.y), half, Vector2(-half.x, half.y)]), 0.0, THICK, cloth)
	for side: float in [-1.0, 1.0]:
		pen.strip(Vector2(-half.x, side * (half.y - 0.035)), Vector2(half.x, side * (half.y - 0.035)), 0.022, THICK, THICK + 0.001, thread)
