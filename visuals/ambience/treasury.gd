class_name Treasury
extends Node3D
## Hazine odalarının zenginliği: zeminde şatonun armasını taşıyan altın kakma, duvarların tepesinde saçaklı kadife,
## yüksek tavanda mumlu dev taç, kapının dışında altın taç. Çarpışmaları yoktur, yerlerini plandan bulur.

const CELL := LevelLayout.CELL
const ROOMS: Array[StringName] = [&"treasury", &"vault"]
const SEAL := 5.2             # m, kakmanın en büyük çapı
const FROM_WALL := 0.75       # m, kakmayla duvarın ortası arasında
const OFF_CENTER := 1.6       # m, vitrin odanın ortasına bu kadar yakınsa kakma onun altına alınır
const STAND := &"furniture/pedestal"
const CORNICE := 0.52         # m, duvarın tepesindeki taşın ortadan çıkıntısı
## Kadifenin asıldığı yükseklik ve boyunun katı: tavanı açık yerde, tavanın altında.
const HIGH := Vector2(3.88, 1.0)
const LOW := Vector2(3.50, 0.64)
## Kadifenin altına ya da önüne eşya gelirse bu katlardan sığan ilkine toplanır; hiçbiri sığmazsa orada asılmaz.
const TUCKED: Array[float] = [1.0, 0.8, 0.64, 0.5, 0.36, 0.24]
const SIGN := &"decor/treasury_crown"
## Kapının üstündeki tacın dibi: kornişin 45 derecelik eğimine yaslanır, aşağıdan gelene bakar. Duvarın ortasından ölçülür.
const SIGN_AT := Vector3(0.0, 3.225, 0.275)
const SIGN_SIZE := 0.85
const PAIR_SIZE := 0.66       # ikisi birden konursa
const GATE_SIGN := Vector3(0.985, 3.300, 0.50)   # boy kapısının tabelasının iki yanında dik durur, tavan kirişine değmez
const GATE_SIGN_SIZE := 0.56
const CROWN_AT := 2.30        # m, tavandan avizenin çemberine
const SAFE_SWING := 0.25      # m, kasanın kapağı açılırken yanına bu kadar taşar

## Alevleri ve ışığı koyar.
var lights: CastleLights

var _velvets: Node3D

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var velvet := theme.rug if theme.rug.a > 0.0 else theme.cloth
	var swag := TreasuryMesh.swag(velvet)
	var tail := TreasuryMesh.tail(velvet)
	_hang(layout, swag, tail)
	EventBus.crew_size_changed.connect(func(_count: int) -> void: _hang(layout, swag, tail), CONNECT_DEFERRED)
	for spot in seals(layout):
		add_child(_seal(spot, velvet, theme.emblem))
	var spots := crowns(layout)
	var sign_mesh := LowPoly.model(SIGN)
	var marks := LowPoly.many(sign_mesh, signs(layout))
	marks.material_override = Railings.paint(theme, sign_mesh)
	add_child(marks)
	add_child(LowPoly.many(TreasuryMesh.crown(velvet, CROWN_AT - TreasuryMesh.TOP), spots))
	for spot in spots:
		lights.add_lamp(&"crown", global_transform * spot)
		var flames: Array[Vector3] = []
		for wick in TreasuryMesh.wicks():
			flames.append(global_transform * spot * wick)
		lights.add_flames(flames, 0.24)

## Raflar oyuncu sayısına göre yükselip alçalır; kadife her seferinde yeniden asılır.
func _hang(layout: LevelLayout, swag: ArrayMesh, tail: ArrayMesh) -> void:
	if _velvets:
		_velvets.queue_free()
	_velvets = Node3D.new()
	add_child(_velvets)
	var ends: Array[Transform3D] = []
	_velvets.add_child(LowPoly.many(swag, swags(layout, ends)))
	if not ends.is_empty():
		_velvets.add_child(LowPoly.many(tail, ends))

static func rooms(layout: LevelLayout) -> Array[LevelLayout.Room]:
	return layout.rooms.filter(func(room: LevelLayout.Room) -> bool: return room.id in ROOMS)

## Kakmaların yerleri; ölçeği çapıdır. Arma, kapıdan girene düz durur.
static func seals(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for room in rooms(layout):
		var middle := room.rect.get_center()
		for p in layout.pieces:
			var at := Vector2(p.pos.x, p.pos.z)
			if p.room == room.id and p.model == STAND and at.distance_to(middle) < OFF_CENTER:
				middle = at
		var free := (middle - room.rect.position).min(room.rect.end - middle)
		var wide := minf(SEAL, (minf(free.x, free.y) - FROM_WALL) * 2.0)
		var spot := Vector3(middle.x, room.floor_y() + LevelLayout.FLOOR_TOP + FloorRugs.OVER_FLOOR, middle.y)
		out.append(Transform3D(Basis(Vector3.UP, _way_in(layout, room, spot)).scaled(Vector3(wide, 1.0, wide)), spot))
	return out

## Odanın ilk kapısının yönü, dik açıya yuvarlanmış.
static func _way_in(layout: LevelLayout, room: LevelLayout.Room, from: Vector3) -> float:
	for o in layout.openings:
		if o.edge == LevelLayout.Edge.DOOR and room.id in [o.a, o.b]:
			return snappedf(atan2(o.pos.x - from.x, o.pos.z - from.z), PI / 2.0)
	return 0.0

## Dev taçların yerleri, çemberlerinin altı: yalnızca iki katlı odada, boşluğun ortasında.
static func crowns(layout: LevelLayout) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for room in rooms(layout):
		if room.voids.is_empty():
			continue
		var gap := Rect2(Vector2(room.voids[0].y, room.voids[0].z), Vector2.ONE)
		for cell in room.voids:
			gap = gap.merge(Rect2(cell.y, cell.z, 1.0, 1.0))
		var middle := gap.get_center() * CELL
		out.append(Transform3D(Basis.IDENTITY, Vector3(middle.x, room.floor_y() + room.height - CROWN_AT, middle.y)))
	return out

## Taçlar kapının öteki odaya bakan yüzündedir, kemerin üstünde. Çerçeveli kapının alınlığını, boy kapısının tabelasını örtmesin
## diye oralarda iki tane konur: direklerin başına, tabelanın iki yanına.
static func signs(layout: LevelLayout) -> Array[Transform3D]:
	var gates := GateFrame.edges(layout)
	var framed := Doorcases.places(layout, LevelLayout.Edge.DOOR)
	var out: Array[Transform3D] = []
	for face in CastleWalls.faces(layout):
		if not face.back or face.back.id not in ROOMS or layout.edges[face.key] != LevelLayout.Edge.DOOR:
			continue
		var wall := face.at * Vector3(0.0, 0.0, Doorcases.FACE)
		var at := SIGN_AT
		var size := SIGN_SIZE
		var lean := Basis(Vector3.RIGHT, PI / 4.0)
		if face.key in gates:
			at = GATE_SIGN
			size = GATE_SIGN_SIZE
			lean = Basis.IDENTITY
		elif framed.any(func(spot: Transform3D) -> bool: return spot.origin.distance_to(wall) < 0.1):
			at.x = Doorcases.POSTS[LevelLayout.Edge.DOOR]
			size = PAIR_SIZE
		for side: float in ([1.0] if at.x == 0.0 else [-1.0, 1.0]):
			out.append(face.at * Transform3D(lean.scaled(Vector3.ONE * size), at * Vector3(side, 1.0, 1.0)))
	return out

## Kilitli kapının ardı hazine odası mı?
static func is_behind(castle: Level, door: Node3D) -> bool:
	var at := castle.to_local(door.global_position)
	return castle.layout.openings.any(func(o: LevelLayout.Opening) -> bool:
		return o.lock != &"" and o.b in ROOMS and o.pos.distance_to(at) < 0.5)

## Kadifelerin yerleri: her duvarın iki köşe arasında kalan boyu eşit bölünür. Eşya yüzünden boş kalan yerin solundaki
## kadifenin sağ ucu `ends` dizisine yazılır; oraya ayrıca bir halka ve sarkan uç asılır.
static func swags(layout: LevelLayout, ends: Array[Transform3D] = []) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var loot := shown_loot(layout) + Doorcases.views(layout) + HidingLooks.pelmets(layout)   # alınlık ile korniş kadifenin altında kalmaz
	var walls: Dictionary[Array, CastleWalls.Face] = {}
	for face in CastleWalls.faces(layout):
		if face.front and face.front.id in ROOMS and face.key.x == face.front.level:
			walls[_place_of(face.at)] = face
	for place in walls:
		var at := walls[place].at
		if walls.has(_place_of(at.translated_local(Vector3.LEFT * CELL))):
			continue
		var last := at
		while walls.has(_place_of(last.translated_local(Vector3.RIGHT * CELL))):
			last = last.translated_local(Vector3.RIGHT * CELL)
		var from := -CELL / 2.0 + _corner(walls, at, -1.0)
		var to := at.origin.distance_to(last.origin) + CELL / 2.0 - _corner(walls, last, 1.0)
		var count := maxi(roundi((to - from) / TreasuryMesh.SPAN), 1)
		var wide := (to - from) / count
		var before := false
		for i in count:
			var x := from + wide * (i + 0.5)
			var hung := _hung_at(walls[place].front, at * Vector3(x, 0.0, CELL / 2.0))
			var fits := false
			for tuck in TUCKED:
				var spot := at * Transform3D(Basis.from_scale(Vector3(wide / TreasuryMesh.SPAN, hung.y * tuck, 1.0)), Vector3(x, hung.x, CORNICE))
				var room_needed := spot * TreasuryMesh.SWAG
				if not loot.any(func(box: AABB) -> bool: return box.intersects(room_needed)):
					out.append(spot)
					fits = true
					break
			if before and not fits:
				ends.append(out[-1] * Transform3D(Basis.IDENTITY, Vector3(TreasuryMesh.SPAN / 2.0, 0.0, 0.0)))
			before = fits
	return out

## Hazine odalarının duvarlarındaki eşyaların, raflarının ve kasanın şu anki yerleri.
static func shown_loot(layout: LevelLayout) -> Array[AABB]:
	var out: Array[AABB] = []
	for p in layout.points:
		if p.room in ROOMS and p.kind == LevelMarker.Kind.SAFE:
			out.append(p.piece.box().grow(SAFE_SWING))
		if p.room not in ROOMS or p.kind not in [LevelMarker.Kind.LOOT, LevelMarker.Kind.TREASURE]:
			continue
		var place := Transform3D(Basis(Vector3.UP, deg_to_rad(p.yaw)), p.pos + Vector3.DOWN * LevelMarker.GRIP)
		out.append(place * LevelKit.bounds(StringName("loot/%s" % p.tag)))
		if p.piece:
			out.append(p.piece.box())
	return out

static func _place_of(at: Transform3D) -> Array:
	return [Vector3i(at.origin.round()), Vector3i(at.basis.z.round())]

## Duvarın `side` ucunu (-1 sol, 1 sağ) öteki duvar kesiyorsa onun eni, yoksa 0.
static func _corner(walls: Dictionary[Array, CastleWalls.Face], at: Transform3D, side: float) -> float:
	var next := at * Transform3D(Basis(Vector3.UP, -side * PI / 2.0), Vector3(side * CELL / 2.0, 0.0, CELL / 2.0))
	return CORNICE if walls.has(_place_of(next)) else 0.0

static func _hung_at(room: LevelLayout.Room, at: Vector3) -> Vector2:
	return HIGH if room.voids.has(Vector3i(room.level + 1, floori(at.x / CELL), floori(at.z / CELL))) else LOW

func _seal(spot: Transform3D, enamel: Color, emblem: StringName) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = preload("../materials/seal.gdshader")
	paint.set_shader_parameter(&"enamel", enamel)
	paint.set_shader_parameter(&"gold", TreasuryMesh.GOLD)
	paint.set_shader_parameter(&"emblem", load("res://visuals/materials/emblems/%s.svg" % emblem))
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE
	var node := MeshInstance3D.new()
	node.mesh = sheet
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.transform = spot
	return node
