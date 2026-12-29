class_name OwnerLantern
extends MeshInstance3D
## Ev sahibinin elindeki fener. Kendisini ve ışığını `animation/owner_view.gd` takar; burası ışığı ayarlar: duvardan
## geçmez, kapı aralığından sahipten önce girer, eşyaların uzun gölgeleri o yürüdükçe odada kayar. Kendisi, fenerin
## uzaktan da seçilen haresidir.

const GROUP := &"owner_lantern"
const REACH := 9.0        # m
const ENERGY := 4.6
## Düşük kalitede gölgesi yoktur; ışık yan odaya sızmasın diye kısık kalır.
const DIM_REACH := 5.5
const DIM_ENERGY := 1.6
const SHADOW_FAR := 24.0  # m, bundan uzaktayken gölgesi çizilmez
const HALO := 1.1         # m, çapı
const GLOW := Color(1.0, 0.66, 0.30, 0.55)

var light: OmniLight3D
var holder: HumanView

var _time := 0.0
var _bright := false

## Sahibin feneri zaten ayarlıysa bir şey yapmaz.
static func tend(owner_view: HumanView) -> void:
	for lamp: OmniLight3D in owner_view.find_children("*", "OmniLight3D", true, false):
		if lamp.get_children().any(func(child: Node) -> bool: return child is OwnerLantern):
			return
		var lantern := OwnerLantern.new()
		lantern.light = lamp
		lantern.holder = owner_view
		lamp.add_child(lantern)
		return

func _ready() -> void:
	add_to_group(GROUP)
	mesh = halo()
	light.omni_attenuation = 1.1
	light.shadow_bias = 0.05
	light.shadow_normal_bias = 1.5
	light.shadow_blur = 1.4
	light.shadow_caster_mask &= ~CastlePaint.OUTER_LAYER
	light.distance_fade_enabled = true
	light.distance_fade_begin = 45.0
	light.distance_fade_length = 10.0
	light.distance_fade_shadow = SHADOW_FAR
	# Işık fenerin içindedir; kendi camı ve telleri onu örtmesin.
	for part: GeometryInstance3D in light.get_parent().find_children("*", "GeometryInstance3D", true, false):
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_set_bright(false)
	var under_doors := DoorGlow.new()
	under_doors.lantern = self
	add_child(under_doors)

func _process(delta: float) -> void:
	_time += delta
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	var wanted := atmosphere != null and atmosphere.quality != CastleAtmosphere.Quality.LOW
	if wanted != _bright:
		_set_bright(wanted)
	var flicker := 1.0 + sin(_time * 8.7) * 0.05 + sin(_time * 14.3 + 1.3) * 0.035
	light.light_energy = (ENERGY if _bright else DIM_ENERGY) * flicker

func _set_bright(value: bool) -> void:
	_bright = value
	light.shadow_enabled = value
	light.omni_range = REACH if value else DIM_REACH

static func halo() -> QuadMesh:
	return Particles.keep([&"halo"], func() -> Resource:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * HALO
		quad.material = _paint()
		return quad)

static func _paint() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.disable_fog = true
	m.albedo_color = GLOW
	var dot := GradientTexture2D.new()
	dot.gradient = Particles.ramp([0.0, 0.10, 0.35, 1.0], [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.14), Color(1, 1, 1, 0)]).gradient
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(1.0, 0.5)
	m.albedo_texture = dot
	# Oyuncunun burnunun dibinde ekranı ağartmasın, duvara girince kenarı kesilmesin.
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	m.distance_fade_min_distance = 0.4
	m.distance_fade_max_distance = 1.4
	m.proximity_fade_enabled = true
	m.proximity_fade_distance = 0.3
	return m
