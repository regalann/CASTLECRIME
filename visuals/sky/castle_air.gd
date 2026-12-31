class_name CastleAir
extends Node3D
## Gökyüzü, ay ışığı ve sis. Rengi temadan gelir; üstüne günün ağarması, evin telaşı ve suyun altı biner.

## Ay güneydoğudadır: avluyu, cepheyi ve doğu ile güney pencerelerini aydınlatır. Gün de oradan ağarır.
const MOON_ANGLES := Vector3(-38, 40, 0)
const UNDERWATER_FOG := 0.22
const UNDERWATER_COLOR := Color("1c6a70")
const DAWN_LIGHT := Color("ffb084")
const DAWN_AIR := Color("c98ba0")
const DAWN_FOG := Color("b97f86")
const SUN := Color("ffd98a")
const SUN_SIZE := 0.10     # rad, yarıçapı
## Vulkan bilmeyen eski kartların çizicisinde gölge düşüren ışıklar üst üste daha parlak biner; avlu gündüze dönmesin.
const OLD_CARD_MOON := 0.55
## Uzak şimşeğin ışığı: [parlaklık, oraya varış süresi (sn)]. İki yumuşak vuruştur; hızlı yanıp sönen ışık göz yorar.
const FLASH: Array[Vector2] = [Vector2(1.0, 0.06), Vector2(0.22, 0.14), Vector2(0.75, 0.06), Vector2(0.0, 0.75)]
const FLASH_LIGHT := Color("dfe7ff")
const FLASH_MOON := 1.6    # ay ışığı en çok bu kadar katı artar
const FLASH_AIR := 0.9
const BLACKOUT_AIR := 0.55
## Ortam ışığı her yüze aynı vurur; ay ve alev değmeyen duvarlar tek renk kalırdı. Bir bölümü ayın karşısından, eğik gelir:
## döşeme, duvarın iki yönü ve tavan gölgede de ayrılır. Gölge düşürmez. [düz kalan pay, yönlü pay]
const FORM := Vector2(0.74, 0.78)
const FORM_ANGLES := Vector3(-42, -125, 0)
## Ayın görüntü katmanı: onu görmeyen kamera ne ışığını ne gölgesini çizer (`MirrorEye`).
const MOON_LAYER := 1 << 14

var theme: CastleTheme
var environment := Environment.new()
var moon := DirectionalLight3D.new()
var form := DirectionalLight3D.new()
## 0 gece, 1 güneş doğmak üzere.
var dawn := 0.0:
	set(value):
		dawn = value
		_mix()
## Sahibin uyanıklığı, 0-1.
var alarm := 0.0:
	set(value):
		alarm = value
		_mix()
## 1 evin ışıkları yanıyor, 0 elektrik kesik: evin içinden yansıyan ışık da azalır, ay kalır.
var power := 1.0:
	set(value):
		power = value
		_mix()
## Bakanın gözü suyun ne kadar altında, 0-1.
var sunk := 0.0:
	set(value):
		sunk = value
		_mix()
## Uzak şimşeğin o anki parlaklığı, 0-1.
var flash := 0.0:
	set(value):
		flash = value
		_sky.set_shader_parameter(&"flash", value)
		_mix()

var _sky := ShaderMaterial.new()
var _moon_share := OLD_CARD_MOON if is_old_card() else 1.0

func _ready() -> void:
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	moon.rotation_degrees = MOON_ANGLES
	moon.layers = MOON_LAYER
	moon.light_cull_mask &= ~CastlePaint.CEILING_LAYER
	# Tavanların ay gölgesini üstlerindeki örtü düşürür (`CastlePaint.roof`).
	moon.shadow_caster_mask &= ~(MoonShelter.LAYER | CastlePaint.CEILING_LAYER)
	moon.light_angular_distance = 0.0
	moon.shadow_enabled = true
	moon.shadow_blur = 1.4
	# Fazlası gölgeyi nesnenin dibinden koparır, tavanın hemen altına da ay ışığı sızdırır.
	moon.shadow_bias = 0.05
	add_child(moon)
	form.rotation_degrees = FORM_ANGLES
	form.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	form.light_specular = 0.0
	form.light_volumetric_fog_energy = 0.0
	add_child(form)
	_sky.shader = preload("night_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	# Gün ağarırken yansımalar birkaç kareye bölünerek yenilenir, oyun takılmaz.
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	environment.tonemap_exposure = 1.15
	environment.fog_enabled = true
	environment.fog_sky_affect = 0.0
	environment.adjustment_enabled = true
	environment.glow_intensity = 0.6
	environment.glow_bloom = 0.04
	environment.glow_hdr_threshold = 1.0
	environment.ssao_radius = 0.9
	environment.ssao_intensity = 2.2
	environment.ssao_light_affect = 0.15
	environment.volumetric_fog_length = 40.0
	environment.volumetric_fog_ambient_inject = 0.2

## Ekran kartı Vulkan bilmiyor, oyun yedek çiziciyle açıldı.
static func is_old_card() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"

## Yeni şatonun havası; gece baştan başlar.
func use_theme(value: CastleTheme) -> void:
	theme = value
	_sky.set_shader_parameter(&"top_color", theme.sky_top)
	_sky.set_shader_parameter(&"horizon_color", theme.sky_horizon)
	_sky.set_shader_parameter(&"hills_color", theme.hills)
	_sky.set_shader_parameter(&"mist_color", theme.fog)
	_sky.set_shader_parameter(&"moon_color", theme.moon)
	_sky.set_shader_parameter(&"clouds", theme.clouds)
	_sky.set_shader_parameter(&"stars", theme.stars)
	_sky.set_shader_parameter(&"aurora", theme.aurora)
	_sky.set_shader_parameter(&"aurora_color", theme.aurora_color)
	environment.adjustment_saturation = theme.saturation
	environment.adjustment_contrast = theme.contrast
	environment.volumetric_fog_density = theme.fog_density * 1.6
	environment.volumetric_fog_albedo = theme.fog.lerp(Color.WHITE, 0.6)
	dawn = 0.0

## Gün doğdu: ayın yerinde güneş.
func sunrise() -> void:
	dawn = 1.0
	_sky.set_shader_parameter(&"sun", 1.0)
	_sky.set_shader_parameter(&"moon_color", SUN)
	_sky.set_shader_parameter(&"moon_size", SUN_SIZE)

## Uzakta şimşek çakar: `way` yönündeki bulutlar içinden, pencereler ve avlu bir an aydınlanır. `crooked` (0-1)
## çizginin biçimidir.
func strike(way: Vector3, crooked: float) -> void:
	_sky.set_shader_parameter(&"bolt", way.normalized())
	_sky.set_shader_parameter(&"crooked", crooked)
	var light := create_tween()
	for beat in FLASH:
		light.tween_property(self, ^"flash", beat.x, beat.y)

func _mix() -> void:
	if theme == null:
		return
	if _sky.get_shader_parameter(&"dawn") != dawn:
		_sky.set_shader_parameter(&"dawn", dawn)
		_sky.set_shader_parameter(&"mist_color", _mist())
	moon.light_color = theme.moonlight.lerp(DAWN_LIGHT, dawn).lerp(FLASH_LIGHT, flash * 0.6)
	moon.light_energy = theme.moonlight_energy * _moon_share * lerpf(1.0, 1.5, dawn) * (1.0 + FLASH_MOON * flash)
	environment.ambient_light_color = theme.ambient.lerp(DAWN_AIR, dawn * 0.55)
	var air := theme.ambient_energy * lerpf(1.0, 1.25, alarm) * lerpf(1.0, 1.3, dawn) * lerpf(BLACKOUT_AIR, 1.0, power) * (1.0 + FLASH_AIR * flash)
	environment.ambient_light_energy = air * FORM.x
	form.light_color = environment.ambient_light_color
	form.light_energy = air * FORM.y
	environment.fog_light_color = _mist().lerp(UNDERWATER_COLOR, sunk)
	environment.fog_density = lerpf(theme.fog_density, UNDERWATER_FOG, sunk)

func _mist() -> Color:
	return theme.fog.lerp(DAWN_FOG, dawn * 0.6)
