class_name ShootingStars
extends MeshInstance3D
## Yıldızlı gecelerde arada bir kayan yıldız. Anı ve yeri şatodan ve soygunun saatinden çıkar: bütün oyuncular aynı
## yıldızı aynı anda, göğün aynı yerinde görür. Gün ağarınca kaymaz.

const EVERY := 14                     # sn, her bu kadar sürede bir tane
const STARRY := 0.5                   # temanın yıldızı bundan seyrekse gök kapalıdır
const FAR := 170.0                    # m; kuleler ve çatılar onu örter
const SIZE := Vector2(110.0, 8.0)     # m, yolunun boyu ve parıltısının eni
const HEIGHT := Vector2(28.0, 60.0)   # derece, yolunun ortasının ufuktan yüksekliği
const FALL := Vector2(14.0, 42.0)     # derece, yolunun eğimi
const SECONDS := 1.0

## Gökyüzünün ortası: buradan bakana göre kayar.
var centre := Vector3.ZERO

var _castle: StringName

func _init() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	mesh = quad
	var paint := ShaderMaterial.new()
	paint.shader = preload("shooting_star.gdshader")
	paint.set_shader_parameter(&"size", SIZE)
	paint.set_shader_parameter(&"flight", 0.0)
	material_override = paint
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	hide()

func setup(layout: LevelLayout, theme: CastleTheme) -> void:
	_castle = theme.id
	var yard := layout.extraction.get_center()
	centre = Vector3(yard.x, 0.0, yard.z)
	if theme.stars >= STARRY:
		EventBus.heist_time_changed.connect(_on_heist_time)

func _on_heist_time(seconds_left: int) -> void:
	if seconds_left < CastleAtmosphere.DAWN_TIME / 2.0:
		return
	var random := RandomNumberGenerator.new()
	random.seed = ("%s %d" % [_castle, seconds_left / EVERY]).hash()
	if random.randi_range(0, EVERY - 1) == seconds_left % EVERY:
		var fall := deg_to_rad(random.randf_range(FALL.x, FALL.y))
		fly(deg_to_rad(random.randf_range(HEIGHT.x, HEIGHT.y)), random.randf() * TAU, -fall if random.randf() < 0.5 else PI + fall)

## `centre`dan bakana göre `up` radyan yukarıda, `around` yönünde bir yıldız kaydırır. `course` 0 ise sağa gider,
## eksisi aşağı döner.
func fly(up: float, around: float, course: float) -> void:
	var gaze := Basis.from_euler(Vector3(up, around, 0.0))
	var spin := Basis(Vector3.BACK, course)
	transform = Transform3D(gaze * spin, centre + gaze * Vector3.FORWARD * FAR)
	show()
	var flight := create_tween()
	flight.tween_property(self, ^"material_override:shader_parameter/flight", 1.0, SECONDS).from(0.0)
	flight.tween_callback(hide)
