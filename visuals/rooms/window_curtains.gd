class_name WindowCurtains
extends Node3D
## Oturulan odaların pencerelerine perde: iki yana toplanıp bağlanmış, eteği esintide kıpırdar. Rengi odanın duvarından
## ayrılır ve hiçbir şatoda kırmızı olmaz; kırmızı perde saklanma yeridir. Pencere açıklığını kapatmaz, çarpışması yoktur.
## Önünde yüksek mobilya, eşya ya da ayna olan pencereye asılmaz.

const COATS: Array[RoomWalls.Coat] = [RoomWalls.Coat.PANEL, RoomWalls.Coat.PAPER, RoomWalls.Coat.RICH]
## Kornişin duvarın ortasından uzaklığı (m): kemerin kilit taşının ya da kütük çerçevenin önünden geçer.
const OUT: Dictionary[StringName, float] = {
	&"wall_archedwindow_open": 0.47, &"wall_archedwindow_gated": 0.47, &"wall_window_open": 0.54, &"wall_window_open_scaffold": 0.54,
}
const ROD_Y := 3.10           # m, duvarın dibinden
const HALF := 1.40            # m, kornişin yarı boyu
const TIE_Y := 1.70
const HEM_Y := 0.98
const FOLDS := 10
## Kumaşın yüksekliği, içeri ve dışarı ucu (duvar boyunca), kıvrımının derinliği.
const ROWS: Array[Vector4] = [
	Vector4(3.09, 0.80, 1.37, 0.030), Vector4(2.62, 0.86, 1.38, 0.036), Vector4(2.12, 1.02, 1.39, 0.034), Vector4(1.73, 1.20, 1.40, 0.020),
	Vector4(1.67, 1.20, 1.40, 0.020), Vector4(1.38, 1.11, 1.41, 0.034), Vector4(HEM_Y + 0.07, 1.04, 1.41, 0.042), Vector4(HEM_Y, 1.03, 1.41, 0.044),
]
const REACH := AABB(Vector3(-1.46, HEM_Y, 0.30), Vector3(2.92, 2.10, 0.34))
const BRASS := Color("a98343")
const LINEN := Color("cfc09c")
const APART := 0.11           # renk çemberinin payı; duvardan en az bu kadar uzak

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var tones := RoomWalls.paints(layout, theme)
	var spots: Array[Transform3D] = []
	var dyes: Array[Color] = []
	for face in windows(layout):
		spots.append(face.at.translated_local(Vector3(0, 0, OUT[face.model])))
		dyes.append(dye(tones[face.front.id], theme))
	if spots.is_empty():
		return
	var skin := ShaderMaterial.new()
	skin.shader = preload("../materials/curtain.gdshader")
	for own in LowPoly.many_by_room(layout, build(theme), spots, skin, dyes):
		add_child(own)

## Perde asılan pencerelerin odaya bakan yüzleri.
static func windows(layout: LevelLayout) -> Array[CastleWalls.Face]:
	var out: Array[CastleWalls.Face] = []
	var taken := WallHangings.kept_clear(layout)
	for face in CastleWalls.faces(layout):
		var room := face.front
		if not OUT.has(face.model) or CastleWalls.is_outdoors(room) or room.dead_end or RoomWalls.coat_of(room) not in COATS:
			continue
		var reach := face.at * REACH
		if not taken.any(func(box: AABB) -> bool: return box.intersects(reach)):
			out.append(face)
	return out

## Şatonun kumaşı; duvarla aynı renkte ya da kırmızıysa çiçeklerinin rengi, o da olmazsa keten.
static func dye(wall: Color, theme: CastleTheme) -> Color:
	for color: Color in [theme.cloth, theme.rug, theme.fabric] + theme.petals:
		var cloth := WallPegsMesh.soft(color)
		if color.a > 0.0 and cloth.s > 0.25 and not is_red(cloth) and hue_gap(cloth, wall) > APART:
			return cloth
	return LINEN

static func is_red(color: Color) -> bool:
	return color.s > 0.25 and (color.h < 0.055 or color.h > 0.90)

static func hue_gap(a: Color, b: Color) -> float:
	var gap := absf(a.h - b.h)
	return minf(gap, 1.0 - gap)

## Başlangıç duvarın dibinde, kornişin altındadır; +Z odaya doğru.
static func build(theme: CastleTheme) -> ArrayMesh:
	var pen := LowPoly.new()
	var turned := Basis(Vector3.BACK, PI / 2.0)
	pen.place = Transform3D(turned, Vector3(HALF, ROD_Y, 0))
	pen.lathe(PackedVector2Array([Vector2(0.020, HALF * 2.0), Vector2(0.020, 0.0)]), 6, BRASS)
	for side: float in [-1.0, 1.0]:
		pen.place = Transform3D(turned, Vector3(side * HALF, ROD_Y, 0))
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.055), Vector2(0.034, 0.030), Vector2(0.040, 0.0), Vector2(0.034, -0.030), Vector2(0.0, -0.055)]), 7, BRASS)
		pen.place = Transform3D.IDENTITY
		pen.box(Rect2(side * 1.32 - 0.016, ROD_Y - 0.035, 0.032, 0.050), -0.30, 0.012, BRASS.darkened(0.2))
		pen.hung_at = TIE_Y
		_drape(pen, side, theme.thread)
		pen.hung_at = INF
		# Bağ ve püskülü.
		pen.box(Rect2(side * 1.30 - 0.115, TIE_Y - 0.032, 0.230, 0.064), -0.036, 0.040, theme.thread)
		pen.place = Transform3D(Basis.IDENTITY, Vector3(side * 1.215, TIE_Y - 0.010, 0.052))
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.020), Vector2(0.020, 0.0), Vector2(0.012, -0.022), Vector2(0.026, -0.130), Vector2(0.0, -0.130)]), 6, theme.thread.darkened(0.12))
		pen.place = Transform3D.IDENTITY
	return pen.commit()

static func _drape(pen: LowPoly, side: float, thread: Color) -> void:
	for r in ROWS.size() - 1:
		for i in FOLDS:
			var a := _at(r, i, side)
			var b := _at(r, i + 1, side)
			var c := _at(r + 1, i + 1, side)
			var d := _at(r + 1, i, side)
			# Kıvrımın bir yanı ışığa, öbürü gölgeye bakar.
			var light := 1.0 if i % 2 else 0.86
			var color := thread.darkened(1.0 - light) if r == ROWS.size() - 2 else Color(light, light, light)
			if side > 0.0:
				pen.triangle(a, b, c, color)
				pen.triangle(a, c, d, color)
			else:
				pen.triangle(a, c, b, color)
				pen.triangle(a, d, c, color)

static func _at(row: int, fold: int, side: float) -> Vector3:
	var at := ROWS[row]
	return Vector3(side * lerpf(at.y, at.z, fold / float(FOLDS)), at.x, at.w * (0.5 if fold % 2 else -0.5))
