class_name VanHaul
extends Node3D
## Çalınanların kamyonetteki yığını. Arabaya konan eşya elden fırlar, kasaya süzülür, ötekilerin üstüne oturur ve
## değeri kadar para fışkırtır. Tablolar kasanın duvarlarına asılır, kocamanlar tavana çıkıp iple bağlanır.
## Kamyonetin eksenlerindedir: +Z önü.

signal landed(at: Vector3, power: float)

const HOLD := AABB(Vector3(-0.88, 0.60, -2.24), Vector3(1.76, 1.52, 2.58))
const ROOF := AABB(Vector3(-0.92, 2.30, -2.34), Vector3(1.84, 4.0, 2.76))
const FLANK := Vector3(-1.04, 1.62, -0.45)  # m, yan duvarın dışında, tabelanın üstünde kalkanın asıldığı yer
const WELL := AABB(Vector3(-0.88, 0.60, -2.02), Vector3(0.15, 1.52, 0.95))   # m, sağ arka tekerleğin kutusu ve üstü boş kalır; soldakine eşya uzanmaz
const HUGE := 1.25          # m, bundan uzunu tavana çıkar
const SLIM := 2.2           # boyu eninin bu katından çok olan yatırılır
const PLATE := 0.13         # m, bundan incesi asılır
const HANG := 1.18          # m, tabloların altı
const SHOWN := 1.25         # kasadakiler uzaktan da seçilsin diye bu kadar büyük durur
const FLIGHT := 0.55        # sn
const SETTLE := 0.7         # sn, oturanın yaylanması
const EVERY := 0.11         # sn, art arda uçanların arası
const NEAR := 5.0           # m, eşya bundan uzakta görünmez olduysa taşıyanın elinden çıkar
const MOUTH := Vector3(0.0, 1.5, -3.2)      # kasaya giren buradan geçer
const POCKET := 0.35        # cepten çıkanın ilk büyüklüğü
const RETRY := 1.0          # sn
const TRIES := 20
const STRAP := 0.07         # m, ipin eni
## İpin yandan tavana dönerken değdiği yerler, kamyonetin yuvarlak köşesi (x, y).
const EAVE: Array[Vector2] = [Vector2(1.0, 2.10), Vector2(0.982, 2.19), Vector2(0.932, 2.258), Vector2(0.870, 2.300)]
const WALL := 0.976         # m, yan duvarın dış yüzü; ipin kancası oradadır
const HOOK := Color("7d8496")
const COIN_VALUE := 25      # eşyanın bu kadarlık değerine bir para fışkırır
const COINS_MAX := 24

## Yere serili kareler ve üstlerindeki yükseklik; yeni eşya en alçak ve en uygun yere konur.
class Heap:
	const STEP := 0.15
	var area: AABB
	var cols: int
	var rows: int
	var tops := PackedFloat32Array()

	func _init(p_area: AABB) -> void:
		area = p_area
		cols = floori(area.size.x / STEP)
		rows = floori(area.size.z / STEP)
		tops.resize(cols * rows)

	## Kutunun durduğu karelere ancak onun üstünden başlanarak konur.
	func fill(box: AABB) -> void:
		var from := ((box.position - area.position) / STEP).round()
		var to := ((box.end - area.position) / STEP).round()
		for row in range(int(from.z), int(to.z)):
			for col in range(int(from.x), int(to.x)):
				tops[row * cols + col] = box.end.y - area.position.y

	## `size` boyundaki eşyanın tabanının ortası; `tallest` yüksekliğe sığmazsa INF. `lure`: çekildiği yer; oradan bir
	## metre uzaklaşmak `pull` kadar (x, z) yükselmeye değer.
	func lay(size: Vector3, lure: Vector2, pull: Vector2, tallest := area.size.y) -> Vector3:
		var wide := clampi(roundi(size.x / STEP), 1, cols)
		var long := clampi(roundi(size.z / STEP), 1, rows)
		var best := Vector2i(-1, -1)
		var least := INF
		var height := 0.0
		for row in rows - long + 1:
			for col in cols - wide + 1:
				var off := (Vector2(col + wide / 2.0, row + long / 2.0) * STEP - lure).abs()
				var cost := off.dot(pull)
				if cost >= least:
					continue
				var top := _top(col, row, wide, long)
				if top + size.y <= tallest and top + cost < least:
					least = top + cost
					best = Vector2i(col, row)
					height = top
		if best.x < 0:
			return Vector3.INF
		for row in range(best.y, best.y + long):
			for col in range(best.x, best.x + wide):
				tops[row * cols + col] = height + size.y
		return area.position + Vector3((best.x + wide / 2.0) * STEP, height, (best.y + long / 2.0) * STEP)

	func _top(col: int, row: int, wide: int, long: int) -> float:
		var top := 0.0
		for r in range(row, row + long):
			for c in range(col, col + wide):
				top = maxf(top, tops[r * cols + c])
		return top

class Flight:
	var node: Node3D
	var from: Transform3D
	var to: Transform3D
	var lift: Vector3   # yolun iki tutamağı
	var aim: Vector3
	var spin: Vector3
	var time := 0.0
	var power := 1.0
	var coins := 0

var _hold := Heap.new(HOLD)
var _roof := Heap.new(ROOF)
## Duvarlarda tablolardan kalan yer (m): karşı, sağ, sol.
var _walls: Array[float] = [HOLD.size.x, HOLD.size.z, HOLD.size.z]
var _flank_free := true
var _flights: Array[Flight] = []
var _settling: Array[Flight] = []
## Henüz bulunamayan eşyalar: (kimlik, değer, kaç kez arandı).
var _waiting: Array[Vector3i] = []
var _takers: Dictionary[int, int] = {}
var _next := 0.0
var _wait := 0.0
var _count := 0
var _random := RandomNumberGenerator.new()
var _straps := MeshInstance3D.new()
var _glitter := Particles.make(9, 1.1, Particles.star_mesh(0.07), Color("ffe27a"))

func _ready() -> void:
	_random.seed = 11
	_hold.fill(WELL)
	_straps.material_override = LowPoly.paint()
	add_child(_straps)
	var m: ParticleProcessMaterial = _glitter.process_material
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(0.75, 0.25, 0.9)
	m.gravity = Vector3.ZERO
	_glitter.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD
	_glitter.position = Vector3(0.0, 0.95, -1.0)
	_glitter.visibility_range_end = 30.0
	_glitter.emitting = false
	add_child(_glitter)
	EventBus.item_picked_up.connect(func(item_id: int, peer_id: int) -> void: _takers[item_id] = peer_id)
	EventBus.item_secured.connect(func(item_id: int, value: int) -> void:
		if not _collect(item_id, value):
			_waiting.append(Vector3i(item_id, value, 0)))

func count() -> int:
	return _count

## Yığının şu anki görüntüsünün kopyası; havada olanlar yerine varmış sayılır.
func copy() -> Node3D:
	var out := Node3D.new()
	for child in get_children():
		if child is GPUParticles3D:
			continue
		var twin: Node3D = child.duplicate()
		out.add_child(twin)
		for flight in _flights + _settling:
			if flight.node == child:
				twin.transform = flight.to
				twin.show()
	return out

## Tavandaki yükün `at` (x, z) noktasındaki yüksekliği (m).
func roof_load(at: Vector2) -> float:
	var spot := ((at - Vector2(ROOF.position.x, ROOF.position.z)) / Heap.STEP).floor()
	return _roof.tops[clampi(int(spot.y), 0, _roof.rows - 1) * _roof.cols + clampi(int(spot.x), 0, _roof.cols - 1)]

func _collect(item_id: int, value: int) -> bool:
	var found := get_tree().root.find_children("Item%d" % item_id, "GameItem", true, false)
	if found.is_empty():
		return false
	var item: GameItem = found[0]
	var model := ItemCatalog.make_model(item.tag, item.large)
	var coins := clampi(value / COIN_VALUE, 3, COINS_MAX)
	var tumbles := not item.tag.begins_with("coin_stack")   # altı açık modeldir
	if to_local(item.global_position).distance_to(MOUTH) < NEAR:
		put(model, item.global_position, 1.0, coins, tumbles)
	else:
		put(model, _hand_of(_takers.get(item_id, 0)), POCKET, coins, tumbles)
	return true

## Taşıyanın elinin kamyonete uzandığı yer; taşıyan bilinmiyorsa kasanın önü.
func _hand_of(peer_id: int) -> Vector3:
	for who: Node3D in get_tree().get_nodes_in_group(&"players"):
		if who.get(&"peer_id") == peer_id:
			var hand := who.global_position + Vector3.UP * float(who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE) * 0.6
			return hand.move_toward(to_global(HOLD.get_center()), 0.6)
	return to_global(MOUTH)

## Tabanının ortası sıfırda olan modeli `from` noktasından (dünya) uçurup yerine koyar. `tumbles` değilse takla atmaz.
func put(model: Node3D, from: Vector3, first_scale := 1.0, coins := 0, tumbles := true) -> void:
	var flight := Flight.new()
	flight.node = model
	flight.coins = coins
	flight.from = Transform3D(Basis.from_scale(Vector3.ONE * first_scale), to_local(from))
	flight.spin = Vector3(_random.randf_range(-1, 1), _random.randf_range(-1, 1), _random.randf_range(-1, 1)).normalized() if tumbles else Vector3.UP
	flight.time = -_next
	var size := ItemCatalog.bounds(model).size
	flight.power = clampf(size.length() * 0.8, 0.25, 1.3)
	flight.to = _place(size)
	var start := flight.from.origin
	var end := flight.to.origin
	if not HOLD.grow(0.1).has_point(end):
		flight.lift = start + Vector3.UP * 3.0
		flight.aim = end + Vector3.UP * 2.2
	elif start.z > HOLD.position.z:   # kamyonetin yanından; köşesini dolanır
		flight.lift = Vector3(signf(start.x) * 2.6, 2.2, -1.5)
		flight.aim = Vector3(signf(start.x) * 1.2, 1.6, -4.6)
	else:
		flight.lift = start.lerp(MOUTH, 0.5) + Vector3.UP * 0.6
		flight.aim = MOUTH.lerp(HOLD.get_center(), clampf(1.0 - start.distance_to(MOUTH), 0.0, 0.6))
	_next += EVERY
	_count += 1
	model.visible = false
	if HOLD.grow(0.1).has_point(end):   # kasa zaten gölgededir
		for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(model)
	_flights.append(flight)

## Modelin kasadaki, duvardaki veya tavandaki duruşu.
func _place(size: Vector3) -> Transform3D:
	var longest := maxf(size.x, maxf(size.y, size.z))
	var plate := size.z < PLATE and minf(size.x, size.y) > 0.4
	if plate and longest < HUGE:
		var hung := _hang(size)
		if hung != Transform3D():
			return hung
	if size.x > HUGE and size.z < 0.4 and _flank_free:
		_flank_free = false
		return Transform3D(Basis(Vector3.UP, -PI / 2.0), FLANK - Vector3(size.z * 0.5, size.y * 0.5, 0.0))
	var shown := Vector3.ONE * (SHOWN if not plate and longest * SHOWN < HUGE else 1.0)
	size *= shown
	# Uzun ve ince olan sırtüstü yatar, ötekilerin yüzü kasanın ağzına dönüktür.
	var pose := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	if plate or size.y > maxf(size.x, size.z) * SLIM:
		pose = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.0, size.z * 0.5, size.y * 0.5))
		size = Vector3(size.x, size.z, size.y)
	pose = pose.scaled_local(shown)
	if longest < HUGE:
		var turn := _random.randf_range(-0.5, 0.5)
		var spot := _hold.lay(_turned(size, turn), Vector2(HOLD.size.x * 0.5, HOLD.size.z * 0.75), Vector2(0.05, 0.26))
		if spot != Vector3.INF:
			return Transform3D(Basis(Vector3.UP, turn), spot) * pose
	# Tavanda yükseklik sınırı yoktur: hiçbir yere sığmayan da yığının en alçak yerine biner.
	var askew := _random.randf_range(-0.16, 0.16)
	return Transform3D(Basis(Vector3.UP, askew), _roof.lay(_turned(size, askew), Vector2(ROOF.size.x * 0.5, ROOF.size.z), Vector2(0.3, 0.3), INF)) * pose

## Boş duvardaki yer; yoksa boş Transform3D.
func _hang(size: Vector3) -> Transform3D:
	# Önce karşıdaki, sonra yanlardan boş olanı.
	for wall: int in [0, 1, 2] if _walls[1] >= _walls[2] else [0, 2, 1]:
		if _walls[wall] < size.x + 0.08:
			continue
		var along := _walls[wall] - size.x * 0.5 - 0.06
		_walls[wall] -= size.x + 0.08
		var y := minf(HANG, HOLD.end.y - size.y - 0.04)
		var tilt := Basis(Vector3.BACK, _random.randf_range(-0.07, 0.07))
		if wall == 0:
			return Transform3D(Basis(Vector3.UP, PI) * tilt, Vector3(HOLD.position.x + along, y, HOLD.end.z - size.z * 0.5))
		var side := 1.0 if wall == 1 else -1.0
		return Transform3D(Basis(Vector3.UP, -side * PI / 2.0) * tilt, Vector3(side * (HOLD.end.x - size.z * 0.5), y, HOLD.position.z + along))
	return Transform3D()

## Dönmüş kutunun yerde kapladığı.
static func _turned(size: Vector3, turn: float) -> Vector3:
	var c := absf(cos(turn))
	var s := absf(sin(turn))
	return Vector3(size.x * c + size.z * s, size.y, size.x * s + size.z * c)

func _process(delta: float) -> void:
	_next = maxf(_next - delta, 0.0)
	if not _waiting.is_empty():
		_search_again(delta)
	for flight in _flights.duplicate():
		_fly(flight, delta)
	for flight in _settling.duplicate():
		_settle(flight, delta)

## Sonradan katılan, eşyanın arabada olduğunu şato kurulmadan duyar.
func _search_again(delta: float) -> void:
	_wait += delta
	if _wait < RETRY:
		return
	_wait = 0.0
	var still: Array[Vector3i] = []
	for item in _waiting:
		if not _collect(item.x, item.y) and item.z < TRIES:
			still.append(item + Vector3i(0, 0, 1))
	_waiting = still

func _fly(flight: Flight, delta: float) -> void:
	flight.time += delta
	if flight.time < 0.0:
		return
	flight.node.visible = true
	var t := minf(flight.time / FLIGHT, 1.0)
	var eased := t * t * (3.0 - 2.0 * t)
	var way := flight.from.origin.bezier_interpolate(flight.lift, flight.aim, flight.to.origin, eased)
	var turn := flight.to.basis * Basis(flight.spin, (1.0 - eased) * TAU)
	flight.node.transform = Transform3D(turn.scaled_local(Vector3.ONE * lerpf(flight.from.basis.get_scale().x, 1.0, minf(t * 2.0, 1.0))), way)
	if t < 1.0:
		return
	_flights.erase(flight)
	flight.time = 0.0
	_settling.append(flight)
	var at := to_global(flight.to.origin)
	Particles.puff(self, at, 6, snappedf(0.35 + 0.3 * flight.power, 0.1), WorldEffects.DUST, 1.0)
	if flight.coins:
		Particles.coin_burst(self, at + Vector3.UP * 0.3, flight.coins, 4.6)
	_glitter.emitting = true
	if flight.to.origin.y >= ROOF.position.y:
		_tie_down()
	landed.emit(flight.to.origin, flight.power)

## Oturan eşya bir ezilip yaylanır.
func _settle(flight: Flight, delta: float) -> void:
	flight.time += delta
	var give := 0.28 * exp(-7.0 * flight.time) * cos(24.0 * flight.time)
	if flight.time > SETTLE:
		give = 0.0
		_settling.erase(flight)
	flight.node.transform = Transform3D(Basis.from_scale(Vector3(1.0 + give * 0.5, 1.0 - give, 1.0 + give * 0.5)) * flight.to.basis, flight.to.origin)

## Tavandakilerin üstünden geçen iki ip; yalnızca en yüksek yerlere değer.
func _tie_down() -> void:
	var cargo := AABB(ROOF.get_center() * Vector3(1, 0, 1), Vector3.ZERO)
	var parts: Array[Array] = []
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var at := global_transform.affine_inverse() * part.global_transform
		var box := at * part.get_aabb()
		if part != _straps and box.position.y > ROOF.position.y - 0.05:
			cargo = box if parts.is_empty() else cargo.merge(box)
			parts.append([part.mesh.generate_triangle_mesh(), at.affine_inverse()])
	var pen := LowPoly.new()
	for share: float in [0.25, 0.75]:
		var z := cargo.position.z + cargo.size.z * share
		var points := PackedVector2Array()
		for corner in EAVE:
			points.append(corner * Vector2(-1.0, 1.0))
		for i in 23:
			var x := -0.825 + i * 0.075
			var top := ROOF.position.y
			for part in parts:
				var hit: Dictionary = (part[0] as TriangleMesh).intersect_ray(part[1] * Vector3(x, cargo.end.y + 0.1, z), (part[1] as Transform3D).basis * Vector3.DOWN)
				if hit:
					top = maxf(top, ((part[1] as Transform3D).affine_inverse() * (hit.position as Vector3)).y)
			points.append(Vector2(x, top + 0.005))
		for i in range(EAVE.size() - 1, -1, -1):
			points.append(EAVE[i])
		var line := _taut(points)
		for i in line.size() - 1:
			var way := line[i + 1] - line[i]
			var along := Vector3(way.x, way.y, 0.0).normalized()
			pen.place = Transform3D(Basis(along, Vector3.BACK.cross(along), Vector3.BACK), Vector3(line[i].x, line[i].y, z))
			pen.strip(Vector2.ZERO, Vector2(way.length(), 0.0), STRAP, 0.0, 0.02, LowPoly.ROPE)
		for side: float in [-1.0, 1.0]:   # iki ucundaki kancalar
			pen.place = Transform3D(Basis(Vector3.BACK * -side, Vector3.UP, Vector3.RIGHT * side), Vector3(side * WALL, EAVE[0].y, z))
			pen.box(Rect2(-0.055, -0.035, 0.11, 0.05), 0.0, 0.034, HOOK)
			pen.box(Rect2(-0.022, -0.085, 0.044, 0.05), 0.0, 0.026, HOOK)
	_straps.mesh = pen.commit()

## Soldan sağa giden noktaların üstüne gerilen ip.
static func _taut(points: PackedVector2Array) -> PackedVector2Array:
	var line := PackedVector2Array()
	for point in points:
		while line.size() > 1 and (line[-1] - line[-2]).cross(point - line[-1]) > 0.0:
			line.remove_at(line.size() - 1)
		line.append(point)
	return line
