class_name MoonShelter
extends RefCounted
## Ayın hiç göremediği döşeme, duvar, merdiven ve mobilya ayın gölge haritasına çizilmez: tavanın altında kalan
## parçanın ay gölgesi zaten görünmez, ama her karede yeniden çizilirdi. Alevlerin gölgesi değişmez.

## Ayın gölgesinin saymadığı çizim katmanı.
const LAYER := 1 << 11
const STATIC: Array[NodePath] = [^"Floors", ^"Walls", ^"Stairs", ^"Furniture"]
const MARGIN := 0.3        # m, parçanın çevresinden bakılan pay
const SNAP := 0.5          # m, bu kadar yakın iki nokta bir sayılır
const E := LevelLayout.Edge

var _layout: LevelLayout
var _toward: Vector3
var _seen: Dictionary[Vector3i, bool] = {}

## `toward`: şatonun eksenlerinde aya doğru.
func _init(layout: LevelLayout, toward: Vector3) -> void:
	_layout = layout
	_toward = toward

## Ayın göremediği parçaları kendi katmanına alır; kaç parça olduğunu döndürür.
static func apply(castle: Level, moon: DirectionalLight3D) -> int:
	var shelter := MoonShelter.new(castle.layout, moon.global_basis.z * castle.global_basis)
	var home := castle.global_transform.affine_inverse()
	var count := 0
	for group in STATIC:
		for mesh: MeshInstance3D in castle.get_node(group).find_children("*", "MeshInstance3D", true, false):
			if mesh.layers == 1 and mesh.mesh and not shelter.is_lit(home * mesh.global_transform * mesh.get_aabb()):
				mesh.layers = LAYER
				count += 1
	return count

## Kutunun herhangi bir yerine ay vurabilir mi? Gökyüzü açık olan yerde her şey aydınlık sayılır.
func is_lit(box: AABB) -> bool:
	var home := _layout.room_at(box.get_center())
	if home and _layout.room_by_id(home).open_sky:
		return true
	box = box.grow(MARGIN)
	for y: float in [0.5, 1.0, 0.12]:
		for x: float in [0.0, 0.5, 1.0]:
			for z: float in [0.0, 0.5, 1.0]:
				var at := box.position + box.size * Vector3(x, y, z)
				var key := Vector3i((at / SNAP).round())
				if not _seen.has(key):
					_seen[key] = _sees_moon(Vector3(key) * SNAP + Vector3.ONE * 0.01)
				if _seen[key]:
					return true
	return false

## Noktadan aya doğru kareden kareye gider. Kapı, pencere ve korkuluk ışığı geçirir.
func _sees_moon(from: Vector3) -> bool:
	const SIZE := Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
	var here := Vector3i((from / SIZE).floor())
	var step := Vector3i(_toward.sign())
	var left := ((Vector3(here) + Vector3(maxi(step.x, 0), maxi(step.y, 0), maxi(step.z, 0))) * SIZE - from) / _toward
	var every := (SIZE / _toward).abs()
	while left[left.min_axis_index()] * _toward.length() < MoonShafts.SKY:
		var axis := left.min_axis_index()
		var next := here
		next[axis] += step[axis]
		if _is_blocked(here, next):
			return false
		here = next
		left[axis] += every[axis]
	return true

func _is_blocked(a: Vector3i, b: Vector3i) -> bool:
	if a.y != b.y:
		return CastleWalls.is_covered(_layout, maxi(a.y, b.y), Vector2i(b.x, b.z))
	var key := Vector4i(a.y, 1, maxi(a.x, b.x), a.z) if a.x != b.x else Vector4i(a.y, 0, maxi(a.z, b.z), a.x)
	var edge: LevelLayout.Edge = _layout.edges.get(key, E.OPEN)
	if edge in CastleWalls.SEE_THROUGH or edge in LevelLayout.EDGE_MODELS or edge in [E.FENCE, E.ROAD]:
		return false
	return not MoonShafts.OPENINGS.has(StringName(String(_layout.edge_model(key)).get_file()))
