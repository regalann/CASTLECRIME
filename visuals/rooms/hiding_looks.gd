class_name HidingLooks
extends RefCounted
## Saklanılan yerler her şatoda ayrıdır: dolabın tepeliği ve ayakları, sandığın önü ile kapağı, perdenin kornişi ve hepsinin
## tahtasına sürülen boya (`CastleTheme.stain`). Kedide kulaklı dolap ve bıyıklı sandık, korsanda dümen ve kuru kafa, ejderhada
## boynuz ve alev. Perdenin ve yatağın kırmızısı değişmez, uzaktan o tanıtır. Parçaları assets/_build/hide_crowns.py,
## hide_chests.py ve hide_pelmets.py çizer; adları temanın kapısınınkidir (`CastleTheme.door`).
##
## Saklanma yerinin kendi modeline, çarpışmasına ve kapaklarına dokunmaz: tepelik dolabınkinin yerine geçer, ötekiler
## üstüne takılır; kapaktakiler kapakla döner. `CastlePaint.upholster`'dan önce çağrılır.

const WARDROBE := &"hide_spots/hide_wardrobe"
const CHEST := &"hide_spots/hide_chest"
const CURTAIN := &"hide_spots/hide_curtain"
const BED := &"hide_spots/hide_bed"
const CREST := "wardrobe_crest"      # dolabın kendi alınlığı
const LID := "chest_lid"
const SEEN := 45.0                   # m, sandığın ve perdenin süsleri bundan uzakta çizilmez
## Kornişin kapladığı yer, perdeye göre; başka süs buraya gelmez.
const PELMET := AABB(Vector3(-1.42, 2.96, -0.34), Vector3(2.84, 0.60, 0.63))
## Taklit sandığın kemiği -> üstüne takılan. Gerçeğinden ayırt edilmesin diye aynı süsleri taşır.
const MIMIC: Dictionary[StringName, StringName] = { &"Hips": &"chest", &"Lid": &"lid" }
const BODY := &"Body"                # taklit sandığın gövdesi

static func dress(castle: Node3D, theme: CastleTheme) -> void:
	if theme.door == &"":
		return
	var paint := _paint(theme)
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		match PieceLooks.name_of(piece):
			WARDROBE:
				(piece.find_child(CREST, true, false) as MeshInstance3D).mesh = part(theme, &"crown")
			CHEST:
				_pin(piece, theme, &"chest")
				_pin(piece.find_child(LID, true, false), theme, &"lid")
			CURTAIN:
				_pin(piece, theme, &"pelmet")
			BED:
				pass
			_:
				continue
		for mesh: MeshInstance3D in piece.find_children("*", "MeshInstance3D", true, false):
			mesh.material_override = paint

## Taklit sandığı, o şatonun sandığı gibi boyar ve süsler. `view`: `MimicView`.
static func disguise(view: Node3D, theme: CastleTheme) -> void:
	var skeleton := view.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	if theme.door == &"" or skeleton.find_children("*", "BoneAttachment3D", true, false):
		return
	var paint := _paint(theme)
	var body := view.find_child(BODY, true, false) as MeshInstance3D
	for surface in body.mesh.get_surface_count():
		if body.mesh.surface_get_material(surface).resource_name == CastlePaint.JOINERY:
			body.set_surface_override_material(surface, paint)
	for bone in MIMIC:
		var hold := BoneAttachment3D.new()
		hold.bone_name = bone
		skeleton.add_child(hold)
		var rest := skeleton.get_bone_global_rest(skeleton.find_bone(bone))
		var worn := _pin(hold, theme, MIMIC[bone])
		worn.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin)
		worn.material_override = paint

## ahead: kornişin önünde de boş kalacak yer, m; tavandan sarkan onu örtmesin.
static func pelmets(layout: LevelLayout, ahead := 0.0) -> Array[AABB]:
	var out: Array[AABB] = []
	for p in layout.pieces:
		if p.model == CURTAIN:
			out.append(p.transform() * PELMET.expand(PELMET.end + Vector3.BACK * ahead))
	return out

## kind: crown, chest, lid, pelmet.
static func part(theme: CastleTheme, kind: StringName) -> Mesh:
	return LowPoly.model(StringName("decor/%s_%s" % [kind, theme.door]))

static func _pin(onto: Node, theme: CastleTheme, kind: StringName) -> MeshInstance3D:
	var one := MeshInstance3D.new()
	one.name = String(kind).to_pascal_case()
	one.mesh = part(theme, kind)
	one.visibility_range_end = SEEN
	if kind == &"chest":
		one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF   # tahtaya yapışıktır
	onto.add_child(one)
	return one

static func _paint(theme: CastleTheme) -> ShaderMaterial:
	var paint := CastlePaint.timber(part(theme, &"crown").surface_get_material(0) as BaseMaterial3D)
	paint.set_shader_parameter(&"stain", Color(theme.stain, 1.0))
	paint.set_shader_parameter(&"stained", theme.stain.a)
	return paint
