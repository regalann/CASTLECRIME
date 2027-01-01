class_name PillarWraps
extends Node3D
## Salonların ortasında duran sütunların süsü: kedi şatosunda tırmalama ipi, saat kulesinde buhar boruları, korsanda ağ
## ve can simidi, buz şatosunda atkı, oyuncakta naneli şeker ve zürafalı boy cetveli, ejderhada altın ejder. Hangisi
## olduğu temada yazar (`CastleTheme.pillar`); üst katlara uzanan sütunun yukarıdaki parçaları `pillar_above` giyer.
## Modelleri assets/_build/pillar_wraps.py çizer. Çarpışmaları yoktur: sütunun kendi kaidesinden dışarı pek taşmazlar.

const PLAIN := &"structure/pillar"
## Önünde sancak asılı olan; süsü onun yönüne bakar.
const DECORATED := &"structure/pillar_decorated"
## Sancağın altından geçebilen tek süs. Ötekiler yalnız düz sütuna sarılır.
const UNDER_THE_BANNER := &"candy"
const EIGHTH := PI / 4.0       # sütun sekizgendir
const SEEN := 48.0             # m
const FINE := 0.5              # uzaktan bakılanı, başka parçaların yarı uzaklığında sadeleşir; bir salonda yirmi tane olabilir

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	var wraps := places(layout, theme)
	for kind: StringName in wraps:
		var mesh := LowPoly.model(StringName("decor/pillar_%s" % kind))
		var paint := WallPegsMesh.paint(theme, mesh)
		for spot: Transform3D in wraps[kind]:
			# Her biri ayrı durur: bakılmayan salondaki çizilmez.
			var one := MeshInstance3D.new()
			one.mesh = mesh
			one.material_override = paint
			one.layers = MoonShelter.LAYER
			one.visibility_range_end = SEEN
			one.lod_bias = FINE
			one.transform = spot
			add_child(one)

## Süsün adı: sarıldığı sütunların yeri. +Z'si odanın ortasına, sancaklı sütunda sancağa bakar.
static func places(layout: LevelLayout, theme: CastleTheme) -> Dictionary[StringName, Array]:
	var out: Dictionary[StringName, Array] = {}
	var pillars := layout.pieces.filter(func(p: LevelLayout.Piece) -> bool: return p.model in [PLAIN, DECORATED])
	for pillar: LevelLayout.Piece in pillars:
		var storeys := pillars.filter(func(p: LevelLayout.Piece) -> bool:
			return p.pos.y < pillar.pos.y - 0.5 and Vector2(p.pos.x - pillar.pos.x, p.pos.z - pillar.pos.z).length() < 0.1).size()
		var kind := theme.pillar if storeys == 0 else theme.pillar_above
		if kind == &"" or (pillar.model == DECORATED) != (kind == UNDER_THE_BANNER):
			continue
		var yaw := deg_to_rad(pillar.yaw)
		if pillar.model == PLAIN:
			var middle := layout.room_by_id(pillar.room).rect.get_center()
			yaw = snappedf(atan2(middle.x - pillar.pos.x, middle.y - pillar.pos.z), EIGHTH) + storeys * EIGHTH
		if not out.has(kind):
			out[kind] = [] as Array[Transform3D]
		out[kind].append(Transform3D(Basis(Vector3.UP, yaw), pillar.pos))
	return out
