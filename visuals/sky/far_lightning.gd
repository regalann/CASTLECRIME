class_name FarLightning
extends Node3D
## Fırtınalı gecelerde arada bir uzakta çakan şimşek, ardından gök gürültüsü. Bütün oyuncular aynısını aynı anda görür
## (`SkyMoment`). Gürültü sayılmaz, sahibi uyandırmaz.

const EVERY := 40                    # sn, her bu kadar sürede bir tane
const HEIGHT := Vector2(32.0, 48.0)  # derece, çıktığı bulutun ufuktan yüksekliği
const OFF_MOON := 50.0               # derece, ayın önüne düşmez
const LATE := Vector2(1.5, 3.0)      # sn, gök ışıktan bu kadar sonra gürlemeye başlar
const THUNDER := &"weather/thunder"

## Aydınlanan gök; `setup`tan önce yazılır.
var air: CastleAir

var _castle: StringName

func setup(_layout: LevelLayout, theme: CastleTheme) -> void:
	_castle = theme.id
	if theme.storm:
		EventBus.heist_time_changed.connect(_on_heist_time)

func _on_heist_time(seconds_left: int) -> void:
	var random := SkyMoment.roll(_castle, EVERY, seconds_left)
	if random:
		var around := deg_to_rad(random.randf_range(OFF_MOON, 360.0 - OFF_MOON)) + air.moon.global_rotation.y
		air.strike(way(deg_to_rad(random.randf_range(HEIGHT.x, HEIGHT.y)), around), random.randf())
		var rumble := create_tween()
		rumble.tween_interval(random.randf_range(LATE.x, LATE.y))
		rumble.tween_callback(EventBus.sound_requested.emit.bind(THUNDER, global_position))

## Ufuktan `up` radyan yukarısı; `around` 0 iken +Z'dir.
static func way(up: float, around: float) -> Vector3:
	return Vector3(sin(around) * cos(up), sin(up), cos(around) * cos(up))
