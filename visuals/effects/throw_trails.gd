class_name ThrowTrails
extends Node3D
## Fırlatılan eşyanın arkasında kalan iz. Elden çıkan eşya bir süre izlenir; hızlıysa iz bırakır, konduysa bırakmaz.

const FAST := 3.5          # m/sn
const WATCH := 2.5         # sn
const SMOKE := Color(1.0, 0.96, 0.86, 0.55)

class Flight:
	var item: Node3D
	var trail: GPUParticles3D
	var last: Vector3
	var left := WATCH

var _flights: Array[Flight] = []

func _ready() -> void:
	EventBus.item_dropped.connect(_on_item_dropped)
	EventBus.item_picked_up.connect(func(item_id: int, _peer_id: int) -> void: _end(item_id))

func _on_item_dropped(item_id: int, _at: Vector3) -> void:
	_end(item_id)
	for item: Node3D in get_tree().get_nodes_in_group(LootGlints.GROUP):
		if item.get(&"item_id") == item_id:
			var flight := Flight.new()
			flight.item = item
			flight.last = item.global_position
			flight.trail = _trail(item)
			_flights.append(flight)

func _trail(item: Node3D) -> GPUParticles3D:
	var size: Vector3 = item.get(&"size") if &"size" in item else Vector3.ONE * 0.3
	var width := snappedf(clampf(minf(size.x, size.z) * 1.1, 0.12, 0.5), 0.1)
	var p := Particles.smoke(26, 0.38, width, SMOKE)
	p.process_material = Particles.keep([&"trail"], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.scale_curve = Particles.fading()
		return m)
	p.emitting = false
	p.top_level = true
	add_child(p)
	return p

func _physics_process(delta: float) -> void:
	for flight: Flight in _flights.duplicate():
		flight.left -= delta
		if flight.left <= 0.0 or not is_instance_valid(flight.item) or not flight.item.is_inside_tree():
			_drop(flight)
			continue
		var at := flight.item.global_position
		flight.trail.global_position = at + Vector3.UP * _half_height(flight.item)
		flight.trail.emitting = at.distance_to(flight.last) / delta > FAST
		flight.last = at

func _half_height(item: Node3D) -> float:
	return (item.get(&"size") as Vector3).y * 0.5 if &"size" in item else 0.0

func _end(item_id: int) -> void:
	for flight: Flight in _flights.duplicate():
		if not is_instance_valid(flight.item) or flight.item.get(&"item_id") == item_id:
			_drop(flight)

## Havadaki izin sönmesi beklenir.
func _drop(flight: Flight) -> void:
	_flights.erase(flight)
	flight.trail.emitting = false
	get_tree().create_timer(flight.trail.lifetime).timeout.connect(flight.trail.queue_free)
