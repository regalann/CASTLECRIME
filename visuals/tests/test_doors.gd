extends TestCase
## Yüzü olan kapılar: konuşan kapı gelene bakar; boy kapısının baykuşu doğru boya çubuğu kaldırır, girişindeki ampuller
## kapının hâlini söyler, girişin önüne başka süs gelmez. Hiçbir kapının kanadı açılırken bir yığının ya da süsün içinden geçmez.

const VISUALS := preload("res://visuals/visuals.tscn")
const HEIGHTS: Array[float] = [1.2, 1.6, 2.3]   # m, şatolarda istenen boylar

func _model(path: String) -> Node3D:
	var model: Node3D = (load("res://assets/%s.glb" % path) as PackedScene).instantiate()
	add_child(model)
	return model

func _gate(wanted: float) -> HeightGate:
	var gate := HeightGate.new()
	gate.wanted = wanted
	gate.setup(Vector2(1.9, 3.0))
	gate.set_physics_process(false)   # kapıyı ağa bağlayan etkileşim burada yok
	add_child(gate)
	return gate

func test_the_talking_door_looks_at_whoever_comes() -> void:
	for model: String in VoiceDoor.FACES.values() + ["voice_door_pirate"]:
		var leaf: MeshInstance3D = _model("obstacles/%s" % model).find_child(VoiceDoorBack.LEAF, true, false)
		var face := VoiceDoorFace.fit(leaf)
		check("%s: ikinci kez takılıyor" % model, VoiceDoorFace.fit(leaf) == face)
		var eyes := leaf.find_children("eye_*", "MeshInstance3D", true, false)
		check("%s: gözü ya da kapağı yok" % model, eyes.size() > 0 and leaf.find_children("lid_*", "MeshInstance3D", true, false).size() == eyes.size())
		for at: Vector3 in [Vector3(-0.9, 1.7, 2.0), Vector3(1.1, 1.5, 2.4), Vector3(0.0, 1.0, 3.0)]:
			face._look = face.toward(leaf.global_transform * (at + Vector3(leaf.position.x, 0.0, 0.0) * -1.0))
			face._pose(0.0)
			var miss := Vector3.ZERO
			for eye: Node3D in eyes:
				var way := (at - leaf.position - eye.position).normalized()
				miss += (eye.basis.z - way) / eyes.size()
			check("%s: %s noktasına bakmıyor, sapma %.2f" % [model, at, miss.length()], miss.length() < 0.12)
		# Gözbebeği hiçbir bakışta göz kapağının ya da yuvarlağının içine girmez.
		for eye: MeshInstance3D in eyes:
			var reach := eye.mesh.get_aabb()
			check("%s: gözbebeği yuvarlağın önünde değil" % model, reach.position.z > 0.10 and reach.get_center().length() < 0.22)
		face._look = Vector2.ZERO
		face._pose(1.0)
		var lid := leaf.find_child("lid_*", true, false) as MeshInstance3D
		var lowest := INF
		for v: Vector3 in lid.mesh.get_faces():
			lowest = minf(lowest, (lid.basis * v).y)
		check("%s: göz kapanmıyor, kapak %.2f" % [model, lowest], lowest < -0.08)

func test_the_owl_lifts_the_bar_for_the_right_height() -> void:
	for wanted in HEIGHTS:
		var gate := _gate(wanted)
		var keeper := GateKeeper.fit(gate)
		check("%.2f m: ikinci kez takılıyor" % wanted, GateKeeper.fit(gate) == keeper)
		var bar := gate.find_child("bar_pole", true, false) as MeshInstance3D
		near("%.2f m: çubuk istenen boyda" % wanted, bar.global_position.y, wanted)
		var frame := GateFrame.fit(gate, false)
		check("%.2f m: girişi ikinci kez kuruluyor" % wanted, GateFrame.fit(gate, false) == frame)
		var beam := _lowest(frame.find_child("gate_frame", false, false) as MeshInstance3D, 0.6, 2.9)
		gate.state = Door.OPEN
		var top := 0.0
		for i in 90:
			keeper._act(1.0 / 60.0, gate.state)
			if i % 9 == 0 or i == 89:
				top = maxf(top, _highest(bar))
		near("%.2f m: kapı açılınca çubuk kalkmıyor" % wanted, bar.global_position.y, GateKeeper.UP)
		check("%.2f m: baykuş tabelaya değiyor, tepesi %.2f, tabela %.2f" % [wanted, top, beam], top < beam)
		gate.state = Door.CLOSED
		for i in 90:
			keeper._act(1.0 / 60.0, gate.state)
		near("%.2f m: kapı kapanınca çubuk inmiyor" % wanted, bar.global_position.y, wanted)
		for wing: Node3D in keeper._wings.values():
			check("%.2f m: kanat açık kaldı" % wanted, wing.basis.get_rotation_quaternion().get_angle() < 0.05)

## `floor_`dan yukarıda, ortadan `wide` kadar içeride kalan en alçak nokta.
func _lowest(part: MeshInstance3D, wide: float, floor_: float) -> float:
	var out := INF
	for v in part.mesh.get_faces():
		if absf(v.x) < wide and v.y > floor_:
			out = minf(out, (part.global_transform * v).y)
	return out

func _highest(part: MeshInstance3D) -> float:
	var out := -INF
	for piece: MeshInstance3D in [part] + part.find_children("*", "MeshInstance3D", true, false):
		for v in piece.mesh.get_faces():
			out = maxf(out, (piece.global_transform * v).y)
	return out

func test_the_owl_watches_whoever_comes() -> void:
	var gate := _gate(1.6)
	var keeper := GateKeeper.fit(gate)
	var eyes := keeper._eyes
	equal("baykuşun gözleri", eyes.size(), 2)
	for at: Vector3 in [Vector3(-1.6, 1.7, 2.0), Vector3(1.9, 0.5, 2.4), Vector3(0.0, 1.0, 1.4), Vector3(0.3, 3.2, 2.0)]:
		keeper._head = keeper.head_angle(at)
		keeper._pose_head(0.0)
		keeper._look = keeper.toward(at)
		keeper._pose(0.0)
		var miss := 0.0
		for eye in eyes:
			miss = maxf(miss, (eye.global_basis.z.normalized() - (at - eye.global_position).normalized()).length())
		check("baykuş %s noktasına bakmıyor, sapma %.2f" % [at, miss], miss < 0.14)
	keeper._look = Vector2.ZERO
	keeper._pose(1.0)
	for lid in keeper._lids:
		var lowest := INF
		for v: Vector3 in (lid as MeshInstance3D).mesh.get_faces():
			lowest = minf(lowest, (lid.basis * v).y)
		check("baykuşun gözü kapanmıyor, kapak %.3f" % lowest, lowest < -0.024)

func test_the_bulbs_tell_how_the_gate_feels() -> void:
	var gate := _gate(1.6)
	var frame := GateFrame.fit(gate, true)
	check("hazine kapısında yıldız ile taç üst üste", frame.find_child("gate_stars", false, false) == null)
	check("öteki kapılarda yıldız yok", GateFrame.fit(_gate(1.2), false).find_child("gate_stars", false, false) != null)
	var lit := func() -> Array: return frame._paint.map(func(m: StandardMaterial3D) -> bool: return m.emission_energy_multiplier > 1.0)
	frame._process(0.01)
	var before: Array = lit.call()
	equal("beklerken ampullerin yarısı yanar", before.count(true), 1)
	frame._process(GateFrame.BEAT[Door.CLOSED] + 0.01)
	check("ampuller sırayla yanmıyor", lit.call() != before)
	for told: Array in [[LockedDoor.REFUSING, "yanlış boyda", true], [Door.OPEN, "doğru boyda", false]]:
		gate.state = told[0]
		frame._process(0.01)
		equal("%s bütün ampuller yanar" % told[1], lit.call(), [true, true])
		var color := frame._paint[0].emission
		check("%s ampullerin rengi yanlış" % told[1], (color.r > color.g) == told[2])

func test_nothing_hangs_over_the_height_gate() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	var atmosphere: CastleAtmosphere = visuals.get_node(^"Atmosphere")
	var gates := 0
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var spots := castle.layout.openings.filter(func(o: LevelLayout.Opening) -> bool: return o.lock == GateFrame.LOCK)
		equal("%d. şatoda boy kapılarının kenarları" % day, GateFrame.edges(castle.layout).size(), spots.size())
		if not spots.is_empty():
			atmosphere.dress(castle, day)
			var shown := _shown(atmosphere)
			for o: LevelLayout.Opening in spots:
				gates += 1
				var back := (castle.global_transform * Transform3D(Basis(Vector3.UP, deg_to_rad(o.yaw)), o.pos + Vector3.UP * LevelLayout.FLOOR_TOP)).affine_inverse()
				for thing: Array in shown:
					var box: AABB = back * (thing[1] as AABB)
					# Direkler ve cetveller kirişe kadar, ortadaki tabela tavana kadar; taçlar kirişin üstündedir.
					var free: bool = not box.intersects(AABB(Vector3(-1.37, 0.05, 0.27), Vector3(2.74, 3.15, 0.33))) and not box.intersects(AABB(Vector3(-0.65, 3.10, 0.27), Vector3(1.30, 0.40, 0.34)))
					check("%d. şatoda boy kapısının girişinden %s geçiyor: %s" % [day, thing[0], box], free)
			atmosphere.undress()
			await frames(1)
		castle.free()
	check("boy kapısı yok", gates >= 4)

## Süslerin adları ve dünyadaki kutuları. Işık huzmesi ve hava katı değildir; 4 m'den büyükler (zemin, gök) sayılmaz.
func _shown(root: Node) -> Array[Array]:
	var out: Array[Array] = []
	for part in root.find_children("*", "GeometryInstance3D", true, false):
		if part.get_parent() is MoonShafts or part is GPUParticles3D or part is CPUParticles3D:
			continue
		var boxes: Array[AABB] = []
		if part is MultiMeshInstance3D:
			var many := (part as MultiMeshInstance3D).multimesh
			for i in many.instance_count:
				boxes.append(part.global_transform * many.get_instance_transform(i) * many.mesh.get_aabb())
		else:
			boxes.append(part.global_transform * part.get_aabb())
		for box in boxes:
			if box.size.length() < 4.0:
				out.append(["%s/%s" % [part.get_parent().name, part.name], box])
	return out

## Kanadın gerçek yolu, süslerin uzak durduğu yoldur: açılırken her açıda DoorLeaf'in çizdiği çeyrek dairede kalır.
func test_leaves_swing_where_the_plan_says() -> void:
	for told: Array in [[Door.new(), LevelLayout.Edge.DOOR], [Door.new(), LevelLayout.Edge.WIDE], [CellDoor.new(), LevelLayout.Edge.CELL], [HeightGate.new(), LevelLayout.Edge.DOOR]]:
		var door: Door = told[0]
		var o := LevelLayout.Opening.new()
		o.edge = told[1]
		o.lock = GateFrame.LOCK if door is HeightGate else &""
		door.setup(o.size())
		door.set_physics_process(false)
		door.set_process(false)
		add_child(door)
		DoorLeaf.fit(door, CastleThemes.for_day(1))
		door.state = Door.OPEN
		var what := "%s, %s" % [o.tag(), o.lock]
		var hinges := door.get_children().filter(func(n: Node) -> bool: return n.has_meta(&"side"))
		equal(what + ": kanat sayısı", DoorLeaf.leaves(o).size(), hinges.size())
		var whole := AABB()
		for box in DoorLeaf.swing(o):
			whole = box if whole.size == Vector3.ZERO else whole.merge(box)
		for k in 4:
			for hinge: Node3D in hinges:
				hinge.rotation.y = door._target_angle(hinge) * k / 3.0
				for leaf: MeshInstance3D in hinge.find_children("*", "MeshInstance3D", true, false):
					var tip := _tip(leaf)
					var near_tip := AABB(tip, Vector3.ZERO).grow(0.02)
					check("%s: %d/3 açıkken ucu %s yolun dışında" % [what, k, tip], k == 0 or _sweeps(o, near_tip))
					check("%s: açıkken ucu %s çizilen kutuda değil" % [what, tip], k < 3 or whole.has_point(tip))
		door.queue_free()

func _sweeps(o: LevelLayout.Opening, box: AABB) -> bool:
	var layout := LevelLayout.new()
	layout.openings.assign([o])
	return DoorLeaf.sweeps(layout, box)

## Kanadın menteşesine en uzak ucundan 10 cm içerisi, kapının ortası başlangıçta.
func _tip(leaf: MeshInstance3D) -> Vector3:
	var hinge := leaf.get_parent() as Node3D
	while not hinge.has_meta(&"side"):
		hinge = hinge.get_parent() as Node3D
	var far := hinge.global_position
	for v in leaf.mesh.get_faces():
		var at := leaf.global_transform * v
		if Vector2(at.x - hinge.global_position.x, at.z - hinge.global_position.z).length() > Vector2(far.x - hinge.global_position.x, far.z - hinge.global_position.z).length():
			far = at
	return far + (hinge.global_position - far).normalized() * Vector3(0.1, 0, 0.1)

## Yığının, tavandan sarkanın içinden kapı kanadı geçmez.
func test_nothing_lies_in_the_way_of_a_leaf() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		var layout: LevelLayout = castle.layout_script.new()
		castle.free()
		var theme := CastleThemes.for_day(day)
		var heaps := RoomHeaps.places(layout, theme)
		for kind: RoomSets.Heap in heaps:
			var box := RoomHeapMesh.build(kind).get_aabb()
			for spot: Transform3D in heaps[kind]:
				check("%d. şatoda %s yığınının içinden kapı geçiyor: %s" % [day, RoomSets.Heap.find_key(kind), spot.origin], not DoorLeaf.sweeps(layout, spot * box))
		var random := RandomNumberGenerator.new()
		random.seed = CeilingHangings.SEED
		var rooms := CeilingHangings.rooms_by_kind(layout, theme)
		for kind: CastleTheme.Hanging in rooms:
			var box := HangingMesh.build(kind).get_aabb()
			for spot in CeilingHangings.places(layout, random, box.size.z, rooms[kind]):
				check("%d. şatoda tavandan sarkan %s kapının yolunda: %s" % [day, CastleTheme.Hanging.find_key(kind), spot.origin], not DoorLeaf.sweeps(layout, spot * box))
