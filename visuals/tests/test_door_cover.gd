extends TestCase
## Kapalı kapının arkası çizilmez; kapı kımıldar kımıldamaz ya da oyuncu elini uzatacak kadar yaklaşınca çizilir. Kapalı
## kanadın hiçbir yerinden arkası görünmez: görünseydi orada oda değil boşluk olurdu.

const E := LevelLayout.Edge
const FAR := 8.0      # m
const FINE := 0.01    # m, yarık ararken
const COARSE := 0.15
const RIM := 0.05     # m, eşiğin üstünde kalan aralık
## Tek kapının kemeri bu yükseklikte başlar (m); üstü duvarın içindedir.
const ARCH := 2.35
const TOP := 2.95     # m, çift kapının
const PIRATES := 6    # sesle açılan kapısı ayrı olan şato

var camera: Camera3D

func before_each() -> void:
	camera = Camera3D.new()
	add_child(camera)
	camera.make_current()
	camera.position = Vector3(0.0, 1.6, FAR)

func _door(edge: LevelLayout.Edge, door: Door = Door.new()) -> Door:
	door.opens_for_creatures = false
	door.setup(LevelLayout.PASSAGES[edge][1])
	add_child(door)
	door.set_physics_process(false)   # kapıyı ağa bağlayan etkileşim burada yok
	DoorCover.over(door)
	return door

func _covers(door: Door) -> Array[Node]:
	return door.find_children("*", "DoorCover", false, false)

func test_it_hides_only_behind_a_shut_door() -> void:
	for edge: LevelLayout.Edge in [E.DOOR, E.WIDE]:
		var door := _door(edge)
		var cover: DoorCover = _covers(door)[0]
		await process_frames(2)
		check("kapalı kapının arkası çiziliyor", cover.visible)
		door.state = Door.OPEN
		await process_frames(1)
		check("kapı açılırken arkası boş kalıyor", not cover.visible)
		door.on_state_changed(true)
		await process_frames(1)
		check("açık kapının arkası boş", not cover.visible)
		door.state = Door.CLOSED
		await process_frames(1)
		check("kapı kapanmadan arkası kayboldu", not cover.visible or door._hinges.all(func(hinge: Node3D) -> bool: return is_zero_approx(hinge.rotation.y)))
		door.on_state_changed(true)
		await process_frames(1)
		check("kapanınca arkası hâlâ çiziliyor", cover.visible)
		door.free()

## Örtünün kalkması çizime bir kare geç yansır; kapıyı açacak olanın gözünde o kare boş görünürdü.
func test_the_next_room_is_ready_for_the_one_who_opens() -> void:
	for edge: LevelLayout.Edge in [E.DOOR, E.WIDE]:
		var door := _door(edge)
		var cover: DoorCover = _covers(door)[0]
		var body := Vector3(door.opening.x * 0.25, 0.0, InteractTuning.DOOR_ARM)   # elin yettiği en uzak yer
		for side: float in [-1.0, 1.0]:
			camera.position = Vector3(body.x, 1.6, body.z * side)
			await process_frames(2)
			check("elin yettiği kapının arkası hazır değil", not cover.visible)
			camera.position.z = FAR * side
			await process_frames(2)
			check("uzaklaşınca arkası hâlâ çiziliyor", cover.visible)
		door.free()

func test_it_fills_what_the_wall_leaves_open() -> void:
	for edge: LevelLayout.Edge in [E.DOOR, E.WIDE]:
		var door := _door(edge)
		DoorCover.over(door)
		equal("aynı kapıya ikinci kez geçince", _covers(door).size(), 1)
		var cover: DoorCover = _covers(door)[0]
		var size := (cover.occluder as QuadOccluder3D).size
		var at := Rect2(cover.position.x - size.x / 2.0, cover.position.y - size.y / 2.0, size.x, size.y)
		var wall := &"wall_doorway" if edge == E.DOOR else &"wall_open_scaffold"
		check("%s: duvarın örtüsüyle arasında aralık var: %s" % [wall, at], at.encloses(CastleOccluders.HOLES[wall]))
		door.free()
	var cell := _door(E.CELL, CellDoor.new())
	check("parmaklığın arkası görünür", _covers(cell).is_empty())

func test_no_shut_door_lets_the_eye_through() -> void:
	for day in range(1, Castles.count() + 1):
		for edge: LevelLayout.Edge in [E.DOOR, E.WIDE]:
			var door := _door(edge)
			DoorLeaf.fit(door, CastleThemes.for_day(day))
			_is_whole("%d. şatonun %s kapısı" % [day, "çift" if edge == E.WIDE else "tek"], door)
			door.free()
	var plain := _door(E.DOOR)
	DoorLeaf.fit(plain)
	_is_whole("düz kapı", plain)
	plain.free()
	for wants: StringName in VoiceDoor.FACES:
		for day: int in [1, PIRATES]:
			var stub := Interaction.new()
			stub.day = day
			var door := VoiceDoor.new()
			door.hub = stub
			var hazard := LevelMarker.new()
			hazard.settings["voice"] = wants
			door.setup_lock(hazard)
			hazard.free()
			_is_whole("%d. şatonun sesle açılan kapısı (%s)" % [day, wants], _door(E.DOOR, door))
			door.free()
			stub.free()

## Kapının önünden arkasına ışınlar: sık satırlar yatık yarığı, sık sütunlar dik yarığı ve iki kanadın arasını bulur.
func _is_whole(what: String, door: Door) -> void:
	var leaves: Array[MeshInstance3D] = []
	leaves.assign(door.find_children("*", "MeshInstance3D", true, false))
	var solids := leaves.map(func(leaf: MeshInstance3D) -> TriangleMesh: return leaf.mesh.generate_triangle_mesh())
	var ways := leaves.map(func(leaf: MeshInstance3D) -> Transform3D: return (door.global_transform.affine_inverse() * leaf.global_transform).affine_inverse())
	var top := TOP if door.opening.x > 2.2 else ARCH
	var hole := Rect2(-door.opening.x / 2.0, RIM, door.opening.x, top - RIM)
	var seen: Array[Vector2] = []
	for step: Vector2 in [Vector2(COARSE, FINE), Vector2(FINE, COARSE)]:
		for i in floori(hole.size.x / step.x):
			for k in floori(hole.size.y / step.y):
				var at := hole.position + step * (Vector2(i, k) + Vector2(0.5, 0.5))
				var from := Vector3(at.x, at.y, 1.0)
				var to := Vector3(at.x, at.y, -1.0)
				if not range(leaves.size()).any(func(n: int) -> bool: return not solids[n].intersect_segment(ways[n] * from, ways[n] * to).is_empty()):
					seen.append(at)
	check("%s kapalıyken arkası görünüyor: %d yer, %s" % [what, seen.size(), seen.slice(0, 3)], seen.is_empty())
