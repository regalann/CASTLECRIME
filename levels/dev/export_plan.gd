extends SceneTree
## Her şatonun planını SVG olarak yazar, uzaktan bakıp gözden geçirmek için:
## godot --headless --path . --script res://levels/dev/export_plan.gd [klasör]

const SCALE := 14.0
const MARGIN := 24.0
const COLORS: Dictionary[LevelMarker.Kind, String] = {
	LevelMarker.Kind.LOOT: "#e0a800", LevelMarker.Kind.HIDE: "#2f9e44", LevelMarker.Kind.HAZARD: "#e03131",
	LevelMarker.Kind.SWITCH: "#9c36b5", LevelMarker.Kind.TOOL: "#1c7ed6", LevelMarker.Kind.PLAYER_SPAWN: "#495057",
	LevelMarker.Kind.OWNER_BED: "#862e9c", LevelMarker.Kind.CELL: "#212529", LevelMarker.Kind.STATION: "#d9480f",
	LevelMarker.Kind.TREASURE: "#0c8599", LevelMarker.Kind.SAFE: "#5c5f66",
}
const PASSAGE_COLORS: Dictionary[LevelLayout.Edge, String] = {
	LevelLayout.Edge.DOOR: "#a5673f", LevelLayout.Edge.WIDE: "#d9b382", LevelLayout.Edge.CRAWL: "#37b24d",
	LevelLayout.Edge.GAP: "#66d9e8", LevelLayout.Edge.CELL: "#495057",
}
const LEGEND := [["eşya", "#e0a800"], ["boy isteyen eşya (gereken boy)", "#e0a800"], ["saklanma", "#2f9e44"], ["engel", "#e03131"],
	["yüksek kol", "#9c36b5"], ["çare", "#1c7ed6"], ["sahibin yatağı", "#862e9c"], ["kapı", "#a5673f"], ["geniş geçiş", "#d9b382"], ["alçak geçit", "#37b24d"], ["giriş eşyası", "#0c8599"], ["kasa", "#5c5f66"]]
const HIDEOUT_LEGEND := [["durak", "#d9480f"], ["doğma yeri", "#495057"], ["kapı", "#a5673f"], ["geniş geçiş", "#d9b382"], ["çit", "#c9a26b"]]

var _out: PackedStringArray = []

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var folder := args[0] if args else "res://levels/docs"
	for i in CastleList.PATHS.size():
		var layout := load(CastleList.PATHS[i].get_basename() + ".gd") as GDScript
		_write(layout.new(), "%d. " % (i + 1), "%s/castle_%02d.svg" % [folder, i + 1])
	_write((load(CastleList.HIDEOUT.get_basename() + ".gd") as GDScript).new(), "Üs: ", "%s/hideout.svg" % folder)
	quit()

func _write(layout: LevelLayout, prefix: String, path: String) -> void:
	_out = []
	var x := MARGIN
	var bottom := 0.0
	var levels := layout.floors.keys()
	levels.sort()
	for level: int in levels:
		var rows := layout.floors[level]
		_floor(layout, level, Vector2(x, MARGIN + 30.0))
		x += rows[0].length() * LevelLayout.CELL * SCALE + MARGIN * 2.0
		bottom = maxf(bottom, rows.size() * LevelLayout.CELL * SCALE)
	var size := Vector2(x, bottom + 100.0)
	var head := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" font-family="sans-serif"><rect width="100%%" height="100%%" fill="#fff"/>' % [size.x, size.y]
	_text(Vector2(MARGIN, 30), prefix + layout.title, 20, "start")
	_legend(Vector2(MARGIN, size.y - 24.0), HIDEOUT_LEGEND if layout.points.any(func(p: LevelLayout.Point) -> bool: return p.kind == LevelMarker.Kind.STATION) else LEGEND)
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(head + "\n" + "\n".join(_out) + "\n</svg>\n")
	print(path)

func _floor(layout: LevelLayout, level: int, origin: Vector2) -> void:
	var at := func(p: Vector3) -> Vector2: return origin + Vector2(p.x, p.z) * SCALE
	for r in layout.rooms:
		if r.level != level:
			continue
		var fill := "#dcefd2" if r.open_sky else "#f4ecdf"
		for c in r.cells:
			_rect(origin + Vector2(c) * LevelLayout.CELL * SCALE, Vector2.ONE * LevelLayout.CELL * SCALE, fill)
	for p in layout.points:
		if p.kind == LevelMarker.Kind.HAZARD and p.zone.has_volume() and layout.room_by_id(p.room).level == level:
			_rect(at.call(p.zone.position), Vector2(p.zone.size.x, p.zone.size.z) * SCALE, "#e0313130")
	for s in layout.stairs:
		if layout.room_by_id(s.room).level == level or layout.room_by_id(s.room).level == level - 1:
			var b := s.box()
			_rect(at.call(b.position), Vector2(b.size.x, b.size.z) * SCALE, "#c9b08a")
			_text(at.call(s.pos), "merdiven", 9)
	for p in layout.pieces:
		if layout.room_by_id(p.room).level == level and not p.stacked:
			var b := p.box()
			if b.position.y < level * LevelLayout.STOREY + 1.5:
				_rect(at.call(b.position), Vector2(b.size.x, b.size.z) * SCALE, "#b08968" if b.size.y > 0.12 else "#ead7c3")
	for key in layout.edges:
		if key.x != level or layout.edges[key] == LevelLayout.Edge.OPEN:
			continue
		var edge := layout.edges[key]
		var middle: Vector2 = at.call(layout.edge_position(key))
		var half := Vector2(2, 0) * SCALE if key.y == 0 else Vector2(0, 2) * SCALE
		if edge == LevelLayout.Edge.ROAD:
			_text(middle, "yol", 9)
			continue
		var thick: float = {LevelLayout.Edge.RAIL: 2.0, LevelLayout.Edge.FENCE: 3.0}.get(edge, 10.0)
		_line(middle - half, middle + half, thick, {LevelLayout.Edge.RAIL: "#495057", LevelLayout.Edge.FENCE: "#c9a26b"}.get(edge, "#868e96"))
		if edge in PASSAGE_COLORS:
			var w: Vector2 = LevelLayout.PASSAGES[edge][1]
			_line(middle - half * w.x / 4.0, middle + half * w.x / 4.0, 11.0, PASSAGE_COLORS[edge])
	for p in layout.points:
		if p.kind in COLORS and layout.room_by_id(p.room).level == level:
			_dot(at.call(p.pos), COLORS[p.kind], p)
			for i in range(1, p.path.size()):
				_line(at.call(p.path[i - 1]), at.call(p.path[i]), 1.5, "#e03131")
	for r in layout.rooms:
		if r.level == level:
			_text(origin + r.rect.get_center() * SCALE, r.title, 13)

func _legend(at: Vector2, items: Array) -> void:
	for item: Array in items:
		_out.append('<circle cx="%.1f" cy="%.1f" r="5" fill="%s"/>' % [at.x + 5.0, at.y - 4.0, item[1]])
		_text(at + Vector2(14, 0), item[0], 11, "start")
		at.x += 32.0 + String(item[0]).length() * 6.2

func _dot(at: Vector2, color: String, p: LevelLayout.Point) -> void:
	var text := String(p.tag)
	if p.kind == LevelMarker.Kind.LOOT:
		var needed := p.pos.y - p.floor_y - Tuning.REACH_ABOVE_HEAD
		text = "%.2f m" % needed if needed > Tuning.HEIGHT_BASE else ""
	elif p.kind == LevelMarker.Kind.HIDE or p.kind == LevelMarker.Kind.PLAYER_SPAWN:
		text = ""
	_out.append('<circle cx="%.1f" cy="%.1f" r="4" fill="%s" stroke="#fff"/>' % [at.x, at.y, color])
	if text:
		_text(at + Vector2(0, -6), text, 8)

func _rect(at: Vector2, size: Vector2, fill: String) -> void:
	_out.append('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s"/>' % [at.x, at.y, size.x, size.y, fill])

func _line(a: Vector2, b: Vector2, width: float, color: String) -> void:
	_out.append('<line x1="%.1f" y1="%.1f" x2="%.1f" y2="%.1f" stroke="%s" stroke-width="%.1f"/>' % [a.x, a.y, b.x, b.y, color, width])

func _text(at: Vector2, text: String, size: int, anchor := "middle") -> void:
	_out.append('<text x="%.1f" y="%.1f" font-size="%d" text-anchor="%s" fill="#212529">%s</text>' % [at.x, at.y, size, anchor, text])
