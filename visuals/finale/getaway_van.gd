class_name GetawayVan
extends VanBody
## Yolda giden kamyonet: tekerlekleri döner, farları yanar, arka kapıları açıktır. Ekip tepesinde oturur, çalınanlar
## kasasındadır.

const MODEL := preload("res://assets/vehicles/getaway_van.glb")
const AXLES: Array[Vector3] = [Vector3(0.84, 0.40, 1.45), Vector3(-0.84, 0.40, 1.45), Vector3(0.84, 0.40, -1.55), Vector3(-0.84, 0.40, -1.55)]
const WHEEL := 0.40        # m, yarıçapı
const HUB := 0.50          # m, tekerleğin iç yüzünün ortadan uzaklığı
const ROOF := 2.30         # m
const GIANT := 3.2         # m, bundan uzunu tepeye oturmaz
## Oturulan yerler, kamyonete göre yeri ve dönüşü: arkaya bakan, şoförün tepesindeki, yine arkaya bakan, yana bakan.
const SEATS: Array[Transform3D] = [
	Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(0.45, ROOF, -2.22)),
	Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD), Vector3(0.0, 1.98, 1.25)),
	Transform3D(Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK), Vector3(-0.45, ROOF, -2.22)),
	Transform3D(Basis(Vector3.FORWARD, Vector3.UP, Vector3.RIGHT), Vector3(-0.88, ROOF, -0.7)),
]
## Beşinci kişiye oturacak yer kalmaz; en kısaları yükün tepesinde ayakta durur.
const TOP := Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3.UP, Vector3(-1.0, 0.0, 0.0)), Vector3(0.1, ROOF, -0.3))

## Tepedekiler, oturma sırasıyla; ayakta duran `TOP`tadır.
var riders: Array[VanRider] = []

var _wheels: Array[Node3D] = []

func _init() -> void:
	_age = OPENS_AFTER
	_swing.reset(Vector3.RIGHT)
	running = true

func build() -> void:
	var piece: Node3D = MODEL.instantiate()
	add_child(piece)
	setup(piece)
	piece.queue_free()
	lights.drive()
	var body: MeshInstance3D = rig.get_child(0)
	var parts := split(body.mesh)
	body.mesh = parts[0]
	for i in AXLES.size():
		var wheel := MeshInstance3D.new()
		wheel.mesh = parts[1 + i]
		wheel.position = AXLES[i]
		add_child(wheel)
		_wheels.append(wheel)

## Ekibi tepesine çıkarır. Gövdeleri `stage` altında kamyonete göre yerlerinde durur, görüntüleri kamyonetle gider.
## `haul` verilirse şatodaki yük de konur. `seats`: oturulan yerler, dolma sırasıyla.
func board(stage: Node3D, crew: Array[FinaleStage.Actor], haul: VanHaul = null, seats: Array[Transform3D] = SEATS) -> void:
	if haul:
		rig.add_child(haul.copy())
	var top: FinaleStage.Actor = null
	if crew.size() > SEATS.size():
		for actor in crew:
			if top == null or actor.tall < top.tall:
				top = actor
	var seated := 0
	for actor in crew:
		var seat := Node3D.new()
		seat.transform = TOP if actor == top else seats[seated]
		if haul and seat.position.y == ROOF:   # tavanda yük varsa onun üstüne çıkar
			seat.position.y += haul.roof_load(Vector2(seat.position.x, seat.position.z))
		stage.add_child(seat)
		var rider := VanRider.new()
		rider.mount = rig
		rider.standing = actor == top
		rider.act_as(actor)
		seat.add_child(rider)
		riders.append(rider)
		seated += int(actor != top)

## Gidilen yol kadar döner.
func roll(way: float) -> void:
	for wheel in _wheels:
		wheel.rotate_x(way / WHEEL)

## Tek parça modelden [gövde, dört tekerlek]. Tekerleğin mesh'i kendi göbeğindedir.
static func split(mesh: Mesh) -> Array[Mesh]:
	var out: Array[Mesh] = []
	for part in AXLES.size() + 1:
		var made := ArrayMesh.new()
		for surface in mesh.get_surface_count():
			var source := MeshDataTool.new()
			source.create_from_surface(mesh, surface)
			var tool := SurfaceTool.new()
			tool.begin(Mesh.PRIMITIVE_TRIANGLES)
			var any := false
			for face in source.get_face_count():
				if _axle_of(source, face) + 1 != part:
					continue
				any = true
				for corner in 3:
					var vertex := source.get_face_vertex(face, corner)
					tool.set_normal(source.get_vertex_normal(vertex))
					tool.set_uv(source.get_vertex_uv(vertex))
					tool.add_vertex(source.get_vertex(vertex) - (AXLES[part - 1] if part else Vector3.ZERO))
			if any:
				tool.set_material(mesh.surface_get_material(surface))
				tool.commit(made)
		out.append(made)
	return out

## Üçgenin tekerleğinin sırası; gövdedeyse -1.
static func _axle_of(source: MeshDataTool, face: int) -> int:
	for i in AXLES.size():
		var inside := true
		for corner in 3:
			var at := source.get_vertex(source.get_face_vertex(face, corner))
			var off := Vector2(at.y - AXLES[i].y, at.z - AXLES[i].z).length()
			inside = inside and off <= WHEEL + 0.012 and absf(at.x) > HUB and signf(at.x) == signf(AXLES[i].x)
		if inside:
			return i
	return -1
