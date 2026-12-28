class_name WaterZone
extends BodyZone
## Yükselip alçalan su. Derinlik tabandan ölçülür, `size.y` en çok ne kadar olabileceğidir.
## Suyu göstermek `visuals/` işidir; yüzeyin o anki yeri `surface_y()`.

## Suyun gideceği derinlik (m). Oyun başlarken su doğrudan burada başlar.
@export var target_depth := 0.0

## Suyun şu anki derinliği (m).
var depth := 0.0

func _ready() -> void:
	depth = minf(target_depth, size.y)

func _physics_process(delta: float) -> void:
	depth = move_toward(depth, clampf(target_depth, 0.0, size.y), BodyTuning.WATER_RISE_SPEED * delta)

func surface_y() -> float:
	return global_position.y + depth
