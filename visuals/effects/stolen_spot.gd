class_name StolenSpot
extends Node3D
## Çalınan eşyanın yerinde kalan: rafta ve yerde tozun ortasında temiz bir leke, duvarda çerçevenin ardındaki
## solmamış yer, bir de alanın renginde kartı. Eşyayı kimin aldığı karttan belli olur. Eşyanın noktasına eklenir,
## raf taşınınca onunla gider.

## Duvara asılı eşyanın ardında kalan. Burada olmayan eşya bir yüzeyde durur, tozda iz bırakır.
const WALLED: Dictionary[StringName, Texture2D] = {
	&"painting_portrait": preload("traces/pale_frame.svg"), &"painting_landscape": preload("traces/pale_frame.svg"),
	&"painting_cat": preload("traces/pale_frame.svg"), &"sword_shield_gold": preload("traces/pale_shield.svg"),
}
const DUSTY := preload("traces/dust_round.svg")
const DUSTY_SQUARE := preload("traces/dust_square.svg")
## Tabanı köşeli eşyalar.
const SQUARE: Array[StringName] = [
	&"chest_gold", &"grandfather_clock", &"mantel_clock", &"ring_box", &"statue_golden_cat", &"bust_marble", &"tray_silver",
	&"gold_stack",
]
const PALE_SHARE := 0.75    # eşyanın yerinin dokudaki payı
const DUST_SHARE := 0.64
const LEAST := 0.14         # m, incecik eşyanın izi de görünsün
const DUST := Color(0.93, 0.89, 0.80, 0.6)
const HAZE := Color(0.80, 0.74, 0.66, 0.2)
const CRUMB := Color("b9a98c")
const BEHIND := 0.5         # m, duvardaki iz bu kadar derine düşer
## Duvarın kabartmaları bu eşyanın arkasından bu kadar öne taşar (m).
const JUTS: Dictionary[StringName, float] = {&"sword_shield_gold": 0.17}
const FAR := 16.0           # m, bundan uzakta iz silinir
const CARD := Vector2(0.20, 0.15)   # m
const LEAN := 0.34          # radyan, çadır gibi duran kartın yatması
const TILT := 0.16          # radyan, çividen sarkan kartın yana yatması
const PAPER := Color("fff6e2")
const INK := Color("1c1926")
const TONGUE := Color("f2596b")
const SETTLE := 1.6         # sn

var _card := MeshInstance3D.new()
var _pop := Spring.new(2.6, 0.3)
var _hung := false
var _size := 1.0
var _age := 0.0

## `marker`: eşyanın noktası, `color`: alanın rengi. Aynı yere ikinci kez iz kalmaz.
static func leave(marker: LevelMarker, color: Color) -> void:
	if marker.has_node(^"StolenSpot"):
		return
	var spot := StolenSpot.new()
	spot.name = "StolenSpot"
	spot.position.y = -LevelMarker.GRIP
	var model := ItemCatalog.make_model(marker.tag, marker.large)
	spot._build(marker.tag, ItemCatalog.bounds(model).size, color)
	model.free()
	marker.add_child(spot)
	var foot := spot.global_position + Vector3.UP * 0.05
	Particles.puff(marker, foot, 5, 0.4, HAZE, 1.1)
	Particles.burst(marker, foot, 12, 1.0, Particles.box_mesh(0.016), CRUMB, 0.9, 3.0)

func _build(tag: StringName, size: Vector3, color: Color) -> void:
	_hung = WALLED.has(tag)
	var mark := Decal.new()
	mark.upper_fade = 0.01
	mark.lower_fade = 0.01
	mark.distance_fade_enabled = true
	mark.distance_fade_begin = FAR * 0.8
	mark.distance_fade_length = FAR * 0.2
	add_child(mark)
	_card.mesh = Particles.keep([&"calling card", color, _hung], func() -> Mesh: return _hanging(color) if _hung else _standing(color))
	_card.material_override = LowPoly.paint()
	_card.visibility_range_end = FAR * 1.5
	add_child(_card)
	if _hung:
		# Duvarın yüzü düz değildir ve eşyanın gerisindedir; iz taşların da üstüne düşer, önündeki kartı boyamaz.
		var front := JUTS.get(tag, 0.0) as float - size.z * 0.5
		mark.texture_albedo = WALLED[tag]
		mark.size = Vector3(size.x, 0.0, size.y) / PALE_SHARE + Vector3.UP * BEHIND
		mark.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.0, size.y * 0.5, front - BEHIND * 0.5))
		mark.normal_fade = 0.3
		_size = clampf(size.x * 2.6, 1.3, 2.2)
		_card.position = Vector3(0.0, size.y * 0.6, front + 0.01)
	else:
		mark.texture_albedo = DUSTY_SQUARE if tag in SQUARE else DUSTY
		mark.modulate = DUST
		mark.size = Vector3(maxf(size.x, LEAST), 0.0, maxf(size.z, LEAST)) / DUST_SHARE + Vector3.UP * 0.1
		mark.normal_fade = 0.6
		_size = clampf(0.9 + maxf(size.x, size.z) * 0.6, 1.0, 1.6)
		# Rafın dışına taşmasın.
		_card.position.z = clampf(size.z * 0.5 - 0.05, 0.0, 0.1)
	_process(0.0)

## Kart yerine fırlayıp yaylanarak durur; çividen sarkan sallanır, ayakta duran döner.
func _process(delta: float) -> void:
	_age += delta
	var grown := _pop.update(delta, Vector3.ONE).x if _age < SETTLE else 1.0
	_card.scale = Vector3.ONE * _size * maxf(grown, 0.01)
	if _hung:
		_card.rotation.z = TILT + (1.0 - grown) * 1.4
	else:
		_card.rotation.y = TILT + (1.0 - grown) * 2.6
	set_process(_age < SETTLE)

## Ayakları yerde, iki yaprağı tepede birleşen kart; yüzü +Z'ye bakar.
static func _standing(color: Color) -> Mesh:
	var pen := LowPoly.new()
	var top := Vector3.UP * CARD.y * cos(LEAN)
	pen.place = _drawing(Transform3D(Basis(Vector3.RIGHT, -LEAN), top))
	_face(pen, color)
	pen.place = _drawing(Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -LEAN), top))
	_leaf(pen, color)
	return pen.commit()

## Tepesinden çiviyle asılı kart.
static func _hanging(color: Color) -> Mesh:
	var pen := LowPoly.new()
	pen.place = _drawing(Transform3D(Basis.IDENTITY, Vector3.UP * 0.02))
	_face(pen, color)
	pen.place = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
	pen.lathe(PackedVector2Array([Vector2(0.0, 0.022), Vector2(0.010, 0.018), Vector2(0.010, 0.012), Vector2(0.004, 0.010), Vector2(0.004, -0.22)]), 7, LowPoly.IRON)
	return pen.commit()

## Levhanın (x, z) noktasını kartın (x, -y) noktasına, kalınlığını kartın yüzüne çevirir. Kartın başlangıcı üst kenarının ortasıdır.
static func _drawing(at: Transform3D) -> Transform3D:
	return at * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)

static func _leaf(pen: LowPoly, color: Color) -> void:
	pen.slab(_sheet(0.0), -0.004, 0.0, color)

## Maskesini takmış, dilini çıkarmış hırsız.
static func _face(pen: LowPoly, color: Color) -> void:
	_leaf(pen, color)
	pen.slab(_sheet(0.014), 0.0, 0.001, PAPER)
	pen.slab(PackedVector2Array([
		Vector2(-0.072, 0.052), Vector2(-0.050, 0.032), Vector2(0.0, 0.041), Vector2(0.050, 0.032), Vector2(0.072, 0.052),
		Vector2(0.050, 0.078), Vector2(0.022, 0.078), Vector2(0.0, 0.064), Vector2(-0.022, 0.078), Vector2(-0.050, 0.078),
	]), 0.001, 0.002, INK)
	for side: float in [-1.0, 1.0]:
		pen.slab(LowPoly.disc(Vector2(side * 0.034, 0.056), 0.014, 9), 0.002, 0.003, PAPER)
		pen.slab(LowPoly.disc(Vector2(side * 0.034 + 0.005, 0.057), 0.006, 6), 0.003, 0.004, INK)
	var grin := PackedVector2Array()
	for i in 9:
		grin.append(Vector2(0.0, 0.088) + Vector2.RIGHT.rotated(PI * i / 8.0) * Vector2(0.040, 0.032))
	pen.slab(grin, 0.001, 0.002, INK)
	pen.slab(LowPoly.disc(Vector2(0.012, 0.117), 0.013, 9), 0.002, 0.003, TONGUE)

static func _sheet(margin: float) -> PackedVector2Array:
	var half := CARD.x / 2.0 - margin
	return PackedVector2Array([Vector2(-half, margin), Vector2(half, margin), Vector2(half, CARD.y - margin), Vector2(-half, CARD.y - margin)])
