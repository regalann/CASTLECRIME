extends SceneTree
## Kat planını yeniden çizer: godot --headless --path . --script res://levels/dev/export_plan.gd

const S := 30.0
const PAD := 30.0
const LEGEND := 70.0
const K := LevelMarker.Kind

func _initialize() -> void:
	var layout: LevelLayout = load("res://levels/layouts/ground_floor.gd").new()
	var out := PackedStringArray()
	var bounds := layout.rooms[0].rect
	for r in layout.rooms:
		bounds = bounds.merge(r.rect)
	var w := bounds.size.x * S + PAD * 2.0
	var h := bounds.size.y * S + PAD * 2.0 + LEGEND
	out.append('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d" font-family="sans-serif">' % [w, h])
	out.append('<rect width="%d" height="%d" fill="#f6f2ea"/><g transform="translate(%d,%d)">' % [w, h, PAD, PAD])
	for r in layout.rooms:
		var fill := "#dfe8d3" if r.open_sky else ("#e3e5ea" if r.floor_look == LevelLayout.Look.STONE else "#fffdf8")
		out.append(_rect(r.rect, fill, 'stroke="#3b3a40" stroke-width="7"'))
	for o in layout.openings:
		var half := o.size.x / 2.0
		var from := Vector2(o.line, o.center - half) if o.on_x else Vector2(o.center - half, o.line)
		var to := Vector2(o.line, o.center + half) if o.on_x else Vector2(o.center + half, o.line)
		var color: String = {&"crawl": "#e0407b", &"cell": "#7c7f88"}.get(o.tag, "#fffdf8")
		out.append('<path d="M%.0f %.0fL%.0f %.0f" stroke="%s" stroke-width="8"/>' % [from.x * S, from.y * S, to.x * S, to.y * S, color])
	for b in layout.blocks:
		if b.box.position.y > 1.0:
			continue
		var fill: String = {LevelLayout.Look.HIDE: "#3f9c7d", LevelLayout.Look.STAND: "#f0d48a", LevelLayout.Look.STONE: "#a9adb8"}.get(b.look, "#c9ad91")
		out.append(_rect(Rect2(b.box.position.x, b.box.position.z, b.box.size.x, b.box.size.z), fill, ""))
	for s in layout.stairs:
		var run := Vector2(s.to.x - s.from.x, s.to.z - s.from.z)
		var side := run.normalized().orthogonal() * s.width / 2.0
		for i in 13:
			var p := Vector2(s.from.x, s.from.z) + run * i / 12.0
			out.append('<path d="M%.0f %.0fL%.0f %.0f" stroke="#7c7f88" stroke-width="2"/>' % [(p + side).x * S, (p + side).y * S, (p - side).x * S, (p - side).y * S])
	for r in layout.rooms:
		var c := r.rect.get_center() * S + Vector2(0, 44 if r.rect.size.y > 3 else 6)
		out.append(_text(c, r.title, 20, "#2b2a30", 'font-weight="bold"'))
	for p in layout.points:
		var at := Vector2(p.pos.x, p.pos.z) * S
		match p.kind:
			K.LOOT:
				var need := p.pos.y - Tuning.REACH_ABOVE_HEAD
				var high := need > Tuning.HEIGHT_BASE
				out.append(_dot(at, 7, "#d9480f" if high else "#e9b10a"))
				if high:
					var inward := (layout.room_by_id(p.room).rect.get_center() * S - at)
					var push := Vector2(0, signf(inward.y) * 22) if absf(inward.y) / layout.room_by_id(p.room).rect.size.y > absf(inward.x) / layout.room_by_id(p.room).rect.size.x else Vector2(signf(inward.x) * 32, 0)
					out.append(_text(at + push + Vector2(0, 5), ("%.2f" % need).replace(".", ","), 14, "#a8380a", ""))
			K.CAT_BED:
				out.append(_dot(at, 13, "#f08a24") + _text(at + Vector2(0, -18), "Kedi", 15, "#a8560a", 'font-weight="bold"'))
			K.OWNER_BED:
				out.append(_dot(at, 13, "#a01c2c") + _text(at + Vector2(46, 5), "Sahip", 15, "#a01c2c", 'font-weight="bold"'))
			K.MILK:
				out.append('<circle cx="%.0f" cy="%.0f" r="7" fill="#fff" stroke="#2b6cb0" stroke-width="3"/>' % [at.x, at.y])
			K.PLAYER_SPAWN:
				out.append(_dot(at, 8, "#2b6cb0"))
	out.append(_text(Vector2(16, 34) * S + Vector2(0, 5), "Araba", 16, "#2b2a30", 'font-weight="bold"'))
	var x := 0.0
	var y := bounds.size.y * S + 48
	for item: Array in [["#e9b10a", "eşya, boy istemez", 185], ["#d9480f", "eşya ve gereken boy (m)", 230], ["#3f9c7d", "saklanma yeri", 160], ["#e0407b", "alçak geçit (en çok 1,58 m)", 255], ["#2b6cb0", "başlangıç, beyazı süt", 0]]:
		out.append(_dot(Vector2(x + 8, y - 5), 8, item[0]) + '<text x="%.0f" y="%.0f" font-size="16" fill="#2b2a30">%s</text>' % [x + 22, y, item[1]])
		x += item[2]
	out.append("</g></svg>")
	var file := FileAccess.open("res://levels/docs/plan.svg", FileAccess.WRITE)
	file.store_string("\n".join(out) + "\n")
	file.close()
	quit()

func _rect(r: Rect2, fill: String, extra: String) -> String:
	return '<rect x="%.0f" y="%.0f" width="%.0f" height="%.0f" fill="%s" %s/>' % [r.position.x * S, r.position.y * S, r.size.x * S, r.size.y * S, fill, extra]

func _dot(at: Vector2, radius: float, fill: String) -> String:
	return '<circle cx="%.0f" cy="%.0f" r="%.0f" fill="%s"/>' % [at.x, at.y, radius, fill]

func _text(at: Vector2, text: String, size: int, fill: String, extra: String) -> String:
	return '<text x="%.0f" y="%.0f" font-size="%d" text-anchor="middle" fill="%s" %s>%s</text>' % [at.x, at.y, size, fill, extra, text]
