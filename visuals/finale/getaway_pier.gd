class_name GetawayPier
extends GetawayRoad
## Denizdeki şatodan karaya giden uzun ahşap iskele. Kamyonetin yanında, suyun içinden bir köpekbalığı yüzgeci gelir.

const PLANK := 0.40        # m, tahtanın eni
const DECK := 2.6          # m, iskelenin yarı eni
const PILE := 4.0          # m, kazıkların arası
const RAIL := 0.82         # m, halatın yüksekliği
const WOOD := Color("7a5c40")
const FIN := Vector3(6.4, 0.0, 7.0)   # yüzgecin kamyonete göre yeri; yandan bakınca burnunun önünde görünür
## Yüzgecin yandan görünüşü (yükseklik, uzunluk); ucu geriye kıvrıktır.
const OUTLINE: Array[Vector2] = [Vector2(-0.70, 0.62), Vector2(-0.10, 0.42), Vector2(0.42, 0.10), Vector2(0.80, -0.34), Vector2(0.96, -0.70), Vector2(0.66, -0.52), Vector2(0.28, -0.40), Vector2(-0.12, -0.42), Vector2(-0.70, -0.56)]

var _fin := Node3D.new()
var _age := 0.0

func setup(theme: CastleTheme) -> void:
	super(theme)
	var pen := LowPoly.new()
	pen.place = Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3.ZERO)
	pen.slab(PackedVector2Array(OUTLINE), -0.06, 0.06, Color("4d6473"))
	var fin := MeshInstance3D.new()
	fin.mesh = pen.commit()
	fin.material_override = LowPoly.paint()
	_fin.add_child(fin)
	var wake := Particles.smoke(64, 1.1, 0.9, Color(0.85, 1.0, 0.97, 0.13))
	wake.position = Vector3(0.0, 0.10, -0.5)
	_fin.add_child(wake)
	add_child(_fin)

func follow(z: float) -> void:
	super(z)
	_fin.position = FIN + Vector3(sin(_age * 0.9) * 0.9, CastleSurroundings.SEA_Y + 0.16 + sin(_age * 1.7) * 0.10, z + sin(_age * 0.6) * 1.6)
	_fin.rotation.y = cos(_age * 0.9) * 0.10

func _process(delta: float) -> void:
	_age += delta

func _land() -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(200.0, 300.0)
	plane.subdivide_width = roundi(plane.size.x / CastleSurroundings.GRID) - 1
	plane.subdivide_depth = roundi(plane.size.y / CastleSurroundings.GRID) - 1
	node.mesh = plane
	node.material_override = CastleSurroundings.sea(_theme)
	node.position.y = CastleSurroundings.SEA_Y
	return node

func _pave() -> MeshInstance3D:
	var pen := LowPoly.new()
	var wood := WOOD * _theme.wood
	for i in roundi(PART / PLANK):
		var z := (i + 0.5) * PLANK
		pen.place = Transform3D(Basis(Vector3.UP, _random.randf_range(-0.012, 0.012)), Vector3(_random.randf_range(-0.06, 0.06), 0.0, z))
		pen.strip(Vector2(-DECK, 0.0), Vector2(DECK, 0.0), PLANK - 0.035, -0.06, 0.03 + _random.randf_range(0.0, 0.012), wood.darkened(_random.randf_range(0.0, 0.25)))
	pen.place = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		pen.strip(Vector2(side * 1.9, 0.0), Vector2(side * 1.9, PART), 0.22, -0.34, -0.06, wood.darkened(0.45))
		for k in roundi(PART / PILE):
			var foot := Vector3(side * (DECK + 0.02), 0.0, (k + 0.5) * PILE)
			pen.place = Transform3D(Basis(Vector3.UP, _random.randf() * TAU), foot)
			pen.lathe(PackedVector2Array([Vector2(0.0, RAIL + 0.16), Vector2(0.10, RAIL + 0.16), Vector2(0.13, -2.0)]), 6, wood.darkened(0.3))
			pen.place = Transform3D.IDENTITY
			_sag(pen, foot + Vector3(0.0, RAIL, 0.0), foot + Vector3(0.0, RAIL, PILE))
	var deck := MeshInstance3D.new()
	deck.mesh = pen.commit()
	deck.material_override = LowPoly.earth()
	return deck

## İki kazık arasında sarkan halat.
func _sag(pen: LowPoly, from: Vector3, to: Vector3) -> void:
	var last := from
	for i in range(1, 7):
		var t := i / 6.0
		var next := from.lerp(to, t) + Vector3.DOWN * 0.20 * 4.0 * t * (1.0 - t)
		pen.place = Transform3D(Basis(Quaternion(Vector3.DOWN, (next - last).normalized())), last)
		pen.rope(last.distance_to(next), 0.05)
		last = next
	pen.place = Transform3D.IDENTITY

func _line_with(part: Node3D) -> void:
	for i in 2:
		_stand(part, Vector3(_random.randf_range(4.8, 8.5), CastleSurroundings.SEA_Y - 0.12, 4.0 + i * 11.0 + _random.randf_range(-2.0, 2.0)), _random.randf() * TAU)
	var rock := LowPoly.new()
	for i in 4:
		var side := 1.0 if i % 2 else -1.0
		var size := _random.randf_range(0.5, 1.5)
		rock.place = Transform3D(Basis(Vector3.UP, _random.randf() * TAU), Vector3(side * _random.randf_range(10.0, 30.0), CastleSurroundings.SEA_Y - 0.4, _random.randf() * PART))
		rock.lathe(PackedVector2Array([Vector2(0.0, size * 1.1), Vector2(size * 0.5, size * 0.95), Vector2(size, 0.0)]), 6, Color("4c5a62").lerp(_theme.ambient, 0.15))
	var rocks := MeshInstance3D.new()
	rocks.mesh = rock.commit()
	rocks.material_override = LowPoly.paint()
	part.add_child(rocks)
