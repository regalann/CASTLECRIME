class_name Portrait
extends ObstacleCreature
## Gözleri oynayan tablo. Yalnızca kendi göz hizasındakini görür (ObstacleRules.portrait_sees); şüphelenir, sonra "HIRSIZ!" diye bağırır.
## Çömelen, kısa kalan veya hizanın üstüne çıkan görünmez. Örtülünce kördür.

enum State { WATCHING, SUSPICIOUS, SHOUTING, COVERED }

const TAG := &"portrait"
const VIEW := "res://animation/portrait_view.tscn"
const MODEL := "res://assets/obstacles/portrait_watcher.glb"
const EYE := 1.75

var _zone: AABB
var _floor_y := 0.0
var _notice := 0.0
var _shout_left := 0.0
var _look_left := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	_zone = p_world.level.global_transform * marker.zone
	_floor_y = p_world.level.global_position.y + marker.floor_y
	global_position.y = _floor_y  # model yerden ölçülür, nokta göz hizasındadır
	_show(VIEW, MODEL)

func on_switch(on: bool, _switch_id: int) -> void:
	_notice = 0.0
	_set_state(State.COVERED if on else State.WATCHING)

func think(delta: float) -> void:
	if state == State.COVERED:
		return
	var body := _in_sight()
	_look_left -= delta
	if body and _look_left <= 0.0:
		_look_left = CreatureTuning.PORTRAIT_LOOK_TIME
		world.gesture(self, &"look_at_point", [body.global_position + Vector3.UP * body.eye_height()])
	if state == State.SHOUTING:
		_shout_left -= delta
		if _shout_left > 0.0:
			return
	_notice = clampf(_notice + (delta if body else -delta), 0.0, CreatureTuning.PORTRAIT_NOTICE_TIME)
	if _notice >= CreatureTuning.PORTRAIT_NOTICE_TIME:
		_notice = 0.0
		_shout_left = CreatureTuning.PORTRAIT_SHOUT_TIME
		_set_state(State.SHOUTING)
		world.gesture(self, &"shout")
		EventBus.noise_made.emit(_eyes(), CastleTuning.PORTRAIT_NOISE, EventBus.NoiseKind.OBSTACLE, 0)
	elif _notice > 0.0:
		_set_state(State.SUSPICIOUS)
	else:
		_set_state(State.WATCHING)

func _eyes() -> Vector3:
	return Vector3(global_position.x, _floor_y + EYE, global_position.z) - global_basis.z * 0.3

## Gördüğü en yakın hırsız. Işıklar sönükken kimseyi görmez.
func _in_sight() -> PlayerBody:
	if world.dark:
		return null
	var best: PlayerBody = null
	for body in world.thieves.loose():
		var at := body.global_position
		if not _zone.has_point(Vector3(at.x, _zone.get_center().y, at.z)) or absf(at.y - _floor_y) > _zone.size.y:
			continue
		var eye := at.y + body.eye_height() - _floor_y
		if ObstacleRules.portrait_sees(eye) and (best == null or flat_distance(at) < flat_distance(best.global_position)) \
				and clear_line(_eyes(), at + Vector3.UP * body.eye_height()):
			best = body
	return best
