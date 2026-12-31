class_name Footprints
extends MultiMeshInstance3D
## Ayakkabıya bulaşanın yerde bıraktığı izler: avludan kar, çamur, is; sudan çıkınca ıslaklık. Birkaç adımda tükenir,
## yerdeki iz de zamanla silinir. İz ayağın boyundadır: cüceninki minicik, devinki koca.

const COUNT := 240                       # yerdeki iz, en çok; yenisi en eskisinin yerine basılır
const STEPS := 18                        # bulaşan, bu kadar adımda tükenir
const WET := Color(0.03, 0.04, 0.07, 0.55)
const SHOE := Vector2(0.17, 0.36)        # m, boy 1,8 iken
const OVER_FLOOR := 0.017                # m, halıların da üstünde
const LEVEL := 0.08                      # m, bundan yüksekte veya alçakta basılan yer döşeme değildir
const SEEK := 0.5                        # sn, sahneye yeni girenlere bu aralıkla bakılır
const GROUPS: Array[StringName] = [&"players", &"castle_owner"]

## Suyun yeri; yoksa ıslak iz de olmaz.
var zones: HazardZones
var puddles: Puddles

var _layout: LevelLayout
var _dirt: Color
var _coats: Dictionary[Node, Color] = {}  # görüntü -> ayağına bulaşanın rengi, saydamlığı ne kadar kaldığıdır
var _clock := 0.0
var _next := 0
var _seek := 0.0

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_layout = layout
	_dirt = theme.dirt
	var quad := QuadMesh.new()
	quad.orientation = PlaneMesh.FACE_Y
	quad.size = SHOE
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	for i in COUNT:
		multimesh.set_instance_color(i, Color.TRANSPARENT)
	var paint := ShaderMaterial.new()
	paint.shader = preload("footprint.gdshader")
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var bounds := AABB()
	for room in layout.rooms:
		var box := AABB(Vector3(room.rect.position.x, room.floor_y(), room.rect.position.y), Vector3(room.rect.size.x, 0.1, room.rect.size.y))
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	custom_aabb = bounds

func _process(delta: float) -> void:
	_clock += delta
	material_override.set_shader_parameter(&"clock", _clock)
	_seek -= delta
	if _seek > 0.0:
		return
	_seek = SEEK
	for group in GROUPS:
		for who in get_tree().get_nodes_in_group(group):
			for view in who.get_children():
				if view.has_signal(&"foot_down") and not _coats.has(view):
					_coats[view] = Color.TRANSPARENT
					view.connect(&"foot_down", _on_foot_down.bind(view, who))
					view.tree_exiting.connect(func() -> void: _coats.erase(view))

func _on_foot_down(side: int, at: Vector3, view: Node3D, who: Node3D) -> void:
	var here := to_local(at)
	if zones and zones.is_submerged(at):
		_coats[view] = WET
		return
	var under := _layout.room_at(here)
	if under == &"" or _layout.on_stairs(here):
		return
	var room := _layout.room_by_id(under)
	if absf(here.y - room.floor_y() - LevelLayout.FLOOR_TOP) > LEVEL:
		return
	if puddles and puddles.is_wet(here):
		WaterSplash.burst(get_parent(), at, 0.6)
		if not room.open_sky:
			_coats[view] = WET
			return
	if room.open_sky and _dirt.a > 0.0:
		_coats[view] = _dirt
	var coat := _coats[view]
	if coat.a <= 0.02 or room.floor_model == LevelLayout.GRASS:
		return
	var height: float = who.get(&"height") if &"height" in who else Tuning.HEIGHT_BASE
	var forward := global_basis.inverse() * view.global_basis.z
	stamp(Vector3(here.x, room.floor_y() + LevelLayout.FLOOR_TOP + OVER_FLOOR, here.z), atan2(forward.x, forward.z), side, height / Tuning.HEIGHT_BASE, coat)
	coat.a = maxf(coat.a - (WET if is_wet(coat) else _dirt).a / STEPS, 0.0)
	_coats[view] = coat

static func is_wet(coat: Color) -> bool:
	return Color(coat, 1.0).is_equal_approx(Color(WET, 1.0))

## `yaw`: burnun baktığı yön; `side`: 0 sol, 1 sağ.
func stamp(at: Vector3, yaw: float, side: int, size: float, coat: Color) -> void:
	multimesh.set_instance_transform(_next, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(size, 1.0, size)), at))
	multimesh.set_instance_color(_next, Color(coat.srgb_to_linear(), coat.a))
	multimesh.set_instance_custom_data(_next, Color(_clock, 1.0 if side == 0 else -1.0, 1.0 if is_wet(coat) else 0.0, 0.0))
	_next = (_next + 1) % COUNT
