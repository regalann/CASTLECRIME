class_name WallPegsMesh
extends RefCounted
## Duvara asılan gündelik şeylerin modelleri ve boyası (assets/_build/pegs.py). Başlangıç duvarın dibinin ortası, +Z odaya
## doğru, z = 0 duvarın yüzü. Çalınacak eşyaya benzemesin diye altın, gümüş ve parlak metal yoktur.

const RAIL_Y := 2.12          # m, askı çıtasının ortası
const WOOD := Color("8a5a38")
const DARK := Color("5d3b26")
const PAPER := Color("efe6cf")
const MODELS: Dictionary[WallPegs.Kind, StringName] = {
	WallPegs.Kind.LADLES: &"ladles", WallPegs.Kind.HERBS: &"herbs", WallPegs.Kind.HATS: &"hats", WallPegs.Kind.SHEETS: &"sheets",
	WallPegs.Kind.TOOLS: &"tools", WallPegs.Kind.TROPHY: &"antlers", WallPegs.Kind.BUNTING: &"bunting", WallPegs.Kind.MIRROR: &"mirror",
	WallPegs.Kind.WIGS: &"wigs", WallPegs.Kind.MAPS: &"map", WallPegs.Kind.CHEESES: &"cheeses", WallPegs.Kind.WHISKS: &"whisks",
	WallPegs.Kind.BUSBIES: &"busbies", WallPegs.Kind.CRYSTALS: &"crystals", WallPegs.Kind.CUPS: &"cups",
}
## Balıkçı şatolarında geyik başının yerine asılan.
const CATCH := &"big_fish"
## Makyaj aynasının camı (m) ve ortası. Yüksekte asılıdır; karşısındaki yüzünü görsün diye öne eğilir.
const GLASS := Vector2(0.72, 0.70)
const GLASS_AT := Vector3(0.0, 2.13, 0.042)
const GLASS_LEAN := 0.16    # radyan
const GLASS_FOOT := Vector3(0.0, 1.66, 0.0)

static func build(kind: WallPegs.Kind, theme: CastleTheme) -> Mesh:
	var fishy := kind == WallPegs.Kind.TROPHY and theme.hanging in [CastleTheme.Hanging.FISH, CastleTheme.Hanging.FLOATS]
	return LowPoly.model(&"decor/peg_%s" % (CATCH if fishy else MODELS[kind]))

## Bütün askıların ortak boyası: modelin kırmızısı şatonun kumaşı, moru ipi olur.
static func paint(theme: CastleTheme, own: BaseMaterial3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("../materials/dyed.gdshader")
	m.set_shader_parameter(&"atlas", own.albedo_texture)
	m.set_shader_parameter(&"finish", own.roughness_texture)
	m.set_shader_parameter(&"cloth", soft(theme.cloth))
	m.set_shader_parameter(&"thread", theme.thread)
	return m

## Bayrağı simsiyah olan şatoda da kumaşın kıvrımı seçilsin.
static func soft(color: Color) -> Color:
	return Color.from_hsv(color.h, color.s * 0.85, clampf(color.v, 0.38, 0.72))

## Makyaj aynasının dibinden öne eğilmesi.
static func leaning() -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, GLASS_LEAN), GLASS_FOOT).translated_local(-GLASS_FOOT)
