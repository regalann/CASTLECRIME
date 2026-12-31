class_name MoonShelter
extends Node
## Ayın hiç göremediği parçalar ayın gölge haritasına çizilmez: tavanın altında kalan parçanın ay gölgesi zaten
## görünmez, ama her karede yeniden çizilirdi. Alevlerin gölgesi değişmez; onlardan yalnız gölgesi hiçbir yere
## düşmeyen döşemeler çıkar.

## Ayın gölgesinin saymadığı çizim katmanı.
const LAYER := 1 << 11
## İki yanı ayrı odaya bakabilen parçalar.
const SHELL: Array[NodePath] = [^"Floors", ^"Walls", ^"Stairs"]
const FLOORS := ^"Floors"
const CEILINGS := ^"Ceilings"
## Odanın içinde duranlar; saklanma yerleri noktaların altındadır.
const INSIDE: Array[NodePath] = [^"Furniture", ^"Markers"]
const MARGIN := 0.3        # m, parçanın çevresinden bakılan pay
const SWING := 0.9         # m, kapağı ya da kanadı açılanın payı
const SNAP := 0.5          # m, bu kadar yakın iki nokta bir sayılır
const LOOK := 0.2          # sn, taşınabilen parçaların yerine bakma aralığı
const STRAY := 0.2         # m, bundan çok oynayanı ay yeniden sayar
const SIZE := Vector3(LevelLayout.CELL, LevelLayout.STOREY, LevelLayout.CELL)
const E := LevelLayout.Edge

var _layout: LevelLayout
var _toward: Vector3
var _home: Transform3D
var _seen: Dictionary[Vector3i, bool] = {}
## Taşınabilen parçalar ve kondukları yerler, aynı sırada.
var _loose: Array[Node3D] = []
var _spots: PackedVector3Array = []
var _next_look := LOOK

## `toward`: şatonun eksenlerinde aya doğru. `home`: dünyadan şatoya.
func _init(layout: LevelLayout, toward: Vector3, home := Transform3D.IDENTITY) -> void:
	_layout = layout
	_toward = toward
	_home = home

## Şatonun ayın göremediği parçalarını kendi katmanına alır.
static func over(castle: Level, moon: DirectionalLight3D) -> MoonShelter:
	var shelter := MoonShelter.new(castle.layout, moon.global_basis.z * castle.global_basis, castle.global_transform.affine_inverse())
	# Döşemenin altı deliktir, ışığı tek yandan keser; tavan tahtası iki yandan da keser.
	var boarded: Dictionary[Vector3i, bool] = {}
	for ceiling: Node3D in castle.get_node(CEILINGS).get_children():
		boarded[_cell_of(ceiling.position)] = true
	for piece: Node3D in castle.get_node(FLOORS).get_children():
		if shelter.lies_on_earth(piece.position) or boarded.has(_cell_of(piece.position + Vector3.DOWN)):
			for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
				mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for group in SHELL:
		shelter.cover(castle.get_node(group))
	shelter.cover(castle.get_node(INSIDE[0]), MARGIN, true)
	shelter.cover(castle.get_node(INSIDE[1]), SWING, true)
	return shelter

## Yeri değişmeyenler için. `inside`: parça bir odanın içindedir, duvarın öte yüzüne vuran ay onu ilgilendirmez.
func cover(root: Node, margin := MARGIN, inside := false) -> void:
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if mesh.layers == 1 and mesh.mesh and not is_lit(_home * mesh.global_transform * mesh.get_aabb(), margin, inside):
			mesh.layers = LAYER

## Taşınabilenler için: yerinden oynayınca ay onu yeniden sayar.
func watch(piece: Node3D) -> void:
	cover(piece, MARGIN, true)
	_loose.append(piece)
	_spots.append(piece.global_position)

func _process(delta: float) -> void:
	_next_look -= delta
	if _next_look > 0.0:
		return
	_next_look = LOOK
	for i in range(_loose.size() - 1, -1, -1):
		var gone := not is_instance_valid(_loose[i])
		# Ağaçtan çıkan parçanın yeri sorulmaz; oynamış sayılır.
		if gone or not _loose[i].is_inside_tree() or _loose[i].global_position.distance_to(_spots[i]) > STRAY:
			if not gone:
				_show_to_moon(_loose[i])
			_loose.remove_at(i)
			_spots.remove_at(i)

## Kutunun herhangi bir yerine ay vurabilir mi? Gökyüzü açık olan yerde her şey aydınlık sayılır.
func is_lit(box: AABB, margin := MARGIN, inside := false) -> bool:
	var home := _layout.room_at(box.get_center())
	if home and _layout.room_by_id(home).open_sky:
		return true
	box = box.grow(margin)
	for y: float in [0.5, 1.0, 0.12]:
		for x: float in [0.0, 0.5, 1.0]:
			for z: float in [0.0, 0.5, 1.0]:
				var at := box.position + box.size * Vector3(x, y, z)
				var key := Vector3i((at / SNAP).round())
				at = Vector3(key) * SNAP + Vector3.ONE * 0.01
				if not _seen.has(key):
					_seen[key] = _sees_moon(at)
				if _seen[key] and (not inside or _is_open_between(box.get_center(), at)):
					return true
	return false

## Altında oda olmayan döşeme mi? Gölgesi düşecek yer yoktur. `at`: karenin ortası, şatonun ekseninde.
func lies_on_earth(at: Vector3) -> bool:
	return _layout.occupant(roundi(at.y / LevelLayout.STOREY) - 1, floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL)) == null

func _show_to_moon(piece: Node3D) -> void:
	for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
		if mesh.layers == LAYER:
			mesh.layers = 1

## İki nokta arasında duvar ya da döşeme yok mu? Köşeyi iki yandan da dolanmayı dener.
func _is_open_between(a: Vector3, b: Vector3) -> bool:
	for order: Vector3i in [Vector3i(0, 2, 1), Vector3i(2, 0, 1)]:
		var here := _cell_of(a)
		var goal := _cell_of(b)
		var free := true
		for i in 3:
			var axis := order[i]
			while free and here[axis] != goal[axis]:
				var next := here
				next[axis] += signi(goal[axis] - here[axis])
				free = not _is_blocked(here, next)
				here = next
		if free:
			return true
	return false

static func _cell_of(at: Vector3) -> Vector3i:
	return Vector3i((at / SIZE).floor())

## Noktadan aya doğru kareden kareye gider. Kapı, pencere ve korkuluk ışığı geçirir.
func _sees_moon(from: Vector3) -> bool:
	var here := _cell_of(from)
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
