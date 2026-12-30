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
const SHAPELY := 0.35       # m, bundan küçük eşya yığında kutu sayılır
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

## Bir eşyanın kapladığı kareler: her karede altının ve üstünün tabanından yüksekliği. Yığında kutusu değil kendisi yer
## tutar; başkası zırhın bacağının üstüne değil yanına iner.
class Shape:
	const CORNERS := 1500     # modelin en çok bu kadar köşesine bakılır
	const SPARSE := 80        # bundan çok karede her kareye dört yerine tek ışın iner
	var size: Vector3
	var wide: int
	var long: int
	var low := PackedFloat32Array()      # eşyanın uğramadığı karede INF
	var high := PackedFloat32Array()

	func _init(p_size: Vector3, heap: Heap) -> void:
		size = p_size
		wide = clampi(roundi(size.x / Heap.STEP), 1, heap.cols)
		long = clampi(roundi(size.z / Heap.STEP), 1, heap.rows)
		low.resize(wide * long)
		high.resize(wide * long)
		high.fill(size.y)

	## Karenin ortası, eşyanın ortasından (m).
	func spot(i: int) -> Vector2:
		return Vector2(i % wide + 0.5 - wide * 0.5, i / wide + 0.5 - long * 0.5) * Heap.STEP

	## `model`in `pose` duruşundaki biçimini çıkarır; köşelerine ve her kareye inip çıkan ışınlara bakar.
	func trace(model: Node3D, pose: Transform3D) -> void:
		low.fill(INF)
		high.fill(0.0)
		var looks := 1 if low.size() > SPARSE else 2
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var at := pose * model.global_transform.affine_inverse() * part.global_transform
			var solid := part.mesh.generate_triangle_mesh()
			var corners := solid.get_faces()
			for i in range(0, corners.size(), maxi(corners.size() / CORNERS, 1)):
				_touch(at * corners[i])
			var back := at.affine_inverse()
			for i in wide * long * looks * looks:
				var look := (Vector2(i % (wide * looks), i / (wide * looks)) + Vector2.ONE * 0.5) / looks - Vector2(wide, long) * 0.5
				for y: float in [size.y + 0.1, -0.1]:
					var hit := solid.intersect_ray(back * Vector3(look.x * Heap.STEP, y, look.y * Heap.STEP), back.basis * Vector3(0.0, -signf(y), 0.0))
					if hit:
						_touch(at * (hit.position as Vector3))

	func _touch(point: Vector3) -> void:
		var i := clampi(floori(point.z / Heap.STEP + long * 0.5), 0, long - 1) * wide + clampi(floori(point.x / Heap.STEP + wide * 0.5), 0, wide - 1)
		low[i] = minf(low[i], point.y)
		high[i] = maxf(high[i], point.y)

## Yere serili kareler ve üstlerindeki yükseklik; yeni eşya en alçak ve en uygun yere konur, altındakilere yaslanır.
class Heap:
	const STEP := 0.10
	const HOLLOW := 1.5       # eşyanın altında kalan ortalama boşluğun bir metresi, bu kadar yükselmeye değer
	const LEAN := 0.24        # eni boyuna eşit eşya en çok bu eğimle yaslanır; yassısı daha çok, dikilen daha az
	const FLATTEST := 2.5
	const LEAST_LEAN := 0.01
	const LEAST_HOLLOW := 0.01
	const LEANS: Array[Vector2] = [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	const PASSES := 3         # yatan eşyanın izi kısalır; altına yeniden bakılır
	const TRIED := 200        # en iyi yerlerden kaçında yaslanması denenir: toplam bu kadar kare
	var area: AABB
	var cols: int
	var rows: int
	var tops := PackedFloat32Array()
	var caps := PackedFloat32Array()      # karedeki yığın bundan yükseğe çıkmaz

	func _init(p_area: AABB, tallest: float) -> void:
		area = p_area
		cols = floori(area.size.x / STEP)
		rows = floori(area.size.z / STEP)
		tops.resize(cols * rows)
		caps.resize(cols * rows)
		caps.fill(tallest)

	## Kutunun durduğu kareler.
	func cells(box: AABB) -> PackedInt32Array:
		var out := PackedInt32Array()
		var from := ((box.position - area.position) / STEP).floor()
		var to := ((box.end - area.position) / STEP).ceil()
		for row in range(maxi(int(from.z), 0), mini(int(to.z), rows)):
			for col in range(maxi(int(from.x), 0), mini(int(to.x), cols)):
				out.append(row * cols + col)
		return out

	## Kutunun durduğu karelere ancak onun üstünden başlanarak konur.
	func fill(box: AABB) -> void:
		for at in cells(box):
			tops[at] = box.end.y - area.position.y

	## Duvara asılanın altına konur, üstüne değil; oradaki yığın şimdiden ona değiyorsa asılmaz.
	func hang(box: AABB) -> bool:
		var under := cells(box)
		for at in under:
			if tops[at] > box.position.y - area.position.y:
				return false
		for at in under:
			caps[at] = minf(caps[at], box.position.y - area.position.y)
		return true

	## Eşyanın tabanının ortası ve yatıklığı; hiçbir yere sığmazsa yeri INF. `lure`: çekildiği yer; oradan bir metre
	## uzaklaşmak `pull` kadar (x, z) yükselmeye değer.
	func lay(shape: Shape, lure: Vector2, pull: Vector2) -> Transform3D:
		var places: Array[Vector3] = []     # (bedeli, sütun, sıra); en ucuzu başta
		var most := clampi(TRIED / shape.low.size(), 1, 6)
		for row in rows - shape.long + 1:
			for col in cols - shape.wide + 1:
				var off := (Vector2(col + shape.wide / 2.0, row + shape.long / 2.0) * STEP - lure).abs()
				var cost := off.dot(pull)
				var limit := places[-1].x if places.size() == most else INF
				if cost >= limit:
					continue
				var rest := _rest(shape, col, row)
				cost += rest.x + rest.y * HOLLOW
				if cost >= limit:
					continue
				places.insert(places.bsearch(Vector3(cost, col, row)), Vector3(cost, col, row))
				if places.size() > most:
					places.pop_back()
		var best := Vector3.INF             # yaslandığı düzlem: (x eğimi, ortasının yüksekliği, z eğimi)
		var middle := Vector2.ZERO
		var least := INF
		for place in places:
			var at := Vector2(place.y + shape.wide * 0.5, place.z + shape.long * 0.5) * STEP
			var plane := _lean(shape, at)
			var cost := plane.y + _hollow(shape, at, plane) * HOLLOW + (at - lure).abs().dot(pull)
			if cost < least:
				least = cost
				best = plane
				middle = at
		if places.is_empty():
			return Transform3D(Basis.IDENTITY, Vector3.INF)
		var squeeze := _squeeze(best)
		for i in shape.low.size():
			if shape.low[i] < INF:
				var spot := shape.spot(i) * squeeze
				var at := _cell(middle + spot)
				tops[at] = maxf(tops[at], best.y + shape.high[i] + best.x * spot.x + best.z * spot.y)
		return Transform3D(Basis(Quaternion(Vector3.UP, Vector3(-best.x, 1.0, -best.z).normalized())), area.position + Vector3(middle.x, best.y, middle.y))

	func _cell(at: Vector2) -> int:
		return clampi(floori(at.y / STEP), 0, rows - 1) * cols + clampi(floori(at.x / STEP), 0, cols - 1)

	## Eşya bu kareye dümdüz konunca tabanının yüksekliği (sığmazsa INF) ve altında kalan ortalama boşluk.
	func _rest(shape: Shape, col: int, row: int) -> Vector2:
		var low := shape.low
		var high := shape.high
		var height := 0.0
		var room := INF
		var total := 0.0
		var count := 0
		var i := 0
		for r in shape.long:
			var at := (row + r) * cols + col
			for c in shape.wide:
				var under := low[i]
				if under < INF:
					var need := tops[at + c] - under
					height = maxf(height, need)
					room = minf(room, caps[at + c] - high[i])
					total += need
					count += 1
				i += 1
		return Vector2(height if height <= room else INF, height - total / maxi(count, 1))

	## Yatan eşyanın yerdeki izi bu kadar kısalır.
	static func _squeeze(plane: Vector3) -> Vector2:
		return Vector2(1.0 / sqrt(1.0 + plane.x * plane.x), 1.0 / sqrt(1.0 + plane.z * plane.z))

	## Eşyanın her karesinin yeri (x, z) ve tabanının orada inebileceği en alçak yer.
	func _spots(shape: Shape, middle: Vector2, plane: Vector3) -> PackedVector3Array:
		var low := shape.low
		var squeeze := _squeeze(plane)
		var out := PackedVector3Array()
		for i in low.size():
			if low[i] < INF:
				var spot := shape.spot(i) * squeeze
				out.append(Vector3(spot.x, tops[_cell(middle + spot)] - low[i], spot.y))
		return out

	## Yaslanan eşyanın altındaki ortalama boşluk.
	func _hollow(shape: Shape, middle: Vector2, plane: Vector3) -> float:
		var spots := _spots(shape, middle, plane)
		var total := 0.0
		for spot in spots:
			total += plane.y + plane.x * spot.x + plane.z * spot.z - spot.y
		return total / maxi(spots.size(), 1)

	## Ağırlığı ortasında olan eşyanın yaslanıp kaldığı düzlem. Yukarıda bir şeye değecekse dümdüz durur.
	func _lean(shape: Shape, middle: Vector2) -> Vector3:
		var steepest := Vector2(minf(shape.size.x / shape.size.y, FLATTEST), minf(shape.size.z / shape.size.y, FLATTEST)) * LEAN
		var flat := _drop(_spots(shape, middle, Vector3.ZERO), Vector2.ZERO)
		if _hollow(shape, middle, flat) < LEAST_HOLLOW:
			return flat
		var best := flat
		for turn in PASSES:
			var spots := _spots(shape, middle, best)
			best = _drop(spots, Vector2(best.x, best.z))
			var step := maxf(steepest.x, steepest.y) * 0.5
			while step > LEAST_LEAN:
				var before := best.y
				for way in LEANS:
					var tried := _drop(spots, (Vector2(best.x, best.z) + way * step).clamp(-steepest, steepest))
					if tried.y < best.y - 0.001:
						best = tried
				if best.y == before:
					step *= 0.5
		var squeeze := _squeeze(best)
		for i in shape.low.size():
			var spot := shape.spot(i) * squeeze
			if shape.low[i] < INF and best.y + shape.high[i] + best.x * spot.x + best.z * spot.y > caps[_cell(middle + spot)]:
				return flat
		return best

	static func _drop(spots: PackedVector3Array, slope: Vector2) -> Vector3:
		var height := -INF
		for spot in spots:
			height = maxf(height, spot.y - slope.x * spot.x - slope.y * spot.z)
		return Vector3(slope.x, height, slope.y)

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

var _hold := Heap.new(HOLD, HOLD.size.y)
var _roof := Heap.new(ROOF, INF)      # tavanda yükseklik sınırı yoktur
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
## Biçimi önceden okunan eşyaların parçaları; ağ, üçgenlerini kendi saklar.
var _studied: Dictionary[StringName, Array] = {}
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

## Şatonun ganimetinin biçimine şato kurulurken bakar: üçgenleri ekran kartından geri okumak soygunda oyunu takar.
func study(castle: Level) -> void:
	for kind: LevelMarker.Kind in [LevelMarker.Kind.LOOT, LevelMarker.Kind.TREASURE, LevelMarker.Kind.SAFE]:
		for marker in castle.markers(kind):
			if marker.tag in _studied:
				continue
			var model := ItemCatalog.make_model(marker.tag, marker.large)
			var meshes: Array[Mesh] = []
			for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
				meshes.append(part.mesh)
				if _is_shapely(ItemCatalog.bounds(model).size * SHOWN):
					part.mesh.generate_triangle_mesh()
			_studied[marker.tag] = meshes
			model.free()

static func _is_shapely(size: Vector3) -> bool:
	return size[size.max_axis_index()] > SHAPELY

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
	model.visible = false
	add_child(model)
	flight.to = _place(size, model)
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
	if HOLD.grow(0.1).has_point(end):   # kasa zaten gölgededir
		for part: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flights.append(flight)

## Modelin kasadaki, duvardaki veya tavandaki duruşu. `model` verilmezse kutu sayılır.
func _place(size: Vector3, model: Node3D = null) -> Transform3D:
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
		var laid := _lay(_hold, size, pose, model, 0.5, Vector2(HOLD.size.x * 0.5, HOLD.size.z * 0.75), Vector2(0.05, 0.26))
		if laid.is_finite():
			return laid
	# Kasaya sığmayan da tavandaki yığının en alçak yerine biner.
	return _lay(_roof, size, pose, model, 0.16, Vector2(ROOF.size.x * 0.5, ROOF.size.z), Vector2(0.3, 0.3))

## `pose` duruşundaki eşyayı en çok `most` radyan çevirip yığına koyar.
func _lay(heap: Heap, size: Vector3, pose: Transform3D, model: Node3D, most: float, lure: Vector2, pull: Vector2) -> Transform3D:
	var turn := _random.randf_range(-most, most)
	pose = Transform3D(Basis(Vector3.UP, turn), Vector3.ZERO) * pose
	var shape := Shape.new(_turned(size, turn), heap)
	if model and _is_shapely(size):
		shape.trace(model, pose)
	return heap.lay(shape, lure, pull) * pose

## Boş duvardaki yer; yoksa boş Transform3D.
func _hang(size: Vector3) -> Transform3D:
	# Önce karşıdaki, sonra yanlardan boş olanı.
	for wall: int in [0, 1, 2] if _walls[1] >= _walls[2] else [0, 2, 1]:
		if _walls[wall] < size.x + 0.08:
			continue
		var along := _walls[wall] - size.x * 0.5 - 0.06
		var y := minf(HANG, HOLD.end.y - size.y - 0.04)
		var tilt := Basis(Vector3.BACK, _random.randf_range(-0.07, 0.07))
		var side := 1.0 if wall == 1 else -1.0
		var hung := Transform3D(Basis(Vector3.UP, -side * PI / 2.0) * tilt, Vector3(side * (HOLD.end.x - size.z * 0.5), y, HOLD.position.z + along))
		if wall == 0:
			hung = Transform3D(Basis(Vector3.UP, PI) * tilt, Vector3(HOLD.position.x + along, y, HOLD.end.z - size.z * 0.5))
		if _hold.hang(hung * AABB(size * Vector3(-0.5, 0.0, -0.5), size)):
			_walls[wall] -= size.x + 0.08
			return hung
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
