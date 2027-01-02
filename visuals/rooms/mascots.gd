class_name Mascots
extends Node3D
## Mobilyada şatonun hayvanı: koltuk ile kanepenin sırtından bakar, uzun kitaplığın alınlığında oturur, mutfak tezgâhının
## arkalığından başını uzatır. Kedide uyuyan kedi, çiftlikte hasır şapkalı kaz, korsanda şapkalı ahtapot, ejderhada ejderha.
## Modellerini assets/_build/mascots.py çizer; başlangıçları mobilyanınkiyle aynıdır, çarpışmaları yoktur.
##
## Yanındaki eşyanın, başka bir parçanın ya da tavanın içine girecekse oraya takılmaz.

const KINDS: Dictionary[StringName, String] = {
	&"furniture/couch": "seat", &"furniture/armchair": "seat",
	&"furniture/bookcase_tall": "shelftop", &"furniture/kitchen_counter": "splash",
}
const SEEN := 32.0        # m
const SNUG := 0.012       # m, yan yana duran mobilyanın değmesi bundan azdır

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	if theme.door == &"":
		return
	var paint: ShaderMaterial
	var spots := places(layout, theme)
	for kind: String in spots:
		var mesh := part(theme, kind)
		if paint == null:
			paint = CastlePaint.timber(mesh.surface_get_material(0) as BaseMaterial3D)
		for spot: Transform3D in spots[kind]:
			var one := MeshInstance3D.new()
			one.name = kind.to_pascal_case()
			one.mesh = mesh
			one.material_override = paint
			one.layers = MoonShelter.LAYER
			one.visibility_range_end = SEEN
			one.transform = spot
			add_child(one, true)

## kind: seat, shelftop, splash.
static func part(theme: CastleTheme, kind: String) -> Mesh:
	return LowPoly.model(StringName("decor/%s_%s" % [kind, theme.door]))

## Süsün çeşidi -> takıldığı yerler.
static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[String, Array]:
	var out: Dictionary[String, Array] = {}
	var full: Array[AABB] = []
	for p in layout.pieces:
		full.append(p.transform() * LevelKit.bounds(p.model))
	for i in layout.pieces.size():
		var p := layout.pieces[i]
		if p.model not in KINDS:
			continue
		var kind := KINDS[p.model]
		var box := (p.transform() * part(theme, kind).get_aabb()).grow(-SNUG)
		var room := layout.room_by_id(layout.room_at(p.pos + Vector3.UP))
		if room == null or box.end.y > room.floor_y() + room.height - CeilingHangings.BEAM:
			continue
		var clear := true
		for j in full.size():
			clear = clear and (j == i or not full[j].intersects(box))
		if clear:
			out.get_or_add(kind, []).append(p.transform())
	return out
