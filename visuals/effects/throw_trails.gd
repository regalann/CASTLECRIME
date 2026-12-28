class_name ThrowTrails
extends Node3D
## Fırlatılan eşyanın ve itilip savrulan oyuncunun arkasında kalan iz. Bir süre izlenir: hızlıysa iz bırakır,
## konduysa bırakmaz.

const FAST := 3.5          # m/sn
const WATCH := 2.5         # sn, eşya
const FLING := 1.2         # sn, itilen oyuncu
const SMOKE := Color(1.0, 0.96, 0.86, 0.55)

class Flight:
	var what: Node3D
	var trail: GPUParticles3D
	var middle: float
	var last: Vector3
	var speed := 0.0
	var left: float

var _flights: Array[Flight] = []

func _ready() -> void:
	EventBus.item_dropped.connect(_on_item_dropped)
	EventBus.item_picked_up.connect(func(item_id: int, _peer_id: int) -> void:
		for flight: Flight in _flights.duplicate():
			if is_instance_valid(flight.what) and flight.what.get(&"item_id") == item_id:
				_drop(flight))

func _on_item_dropped(item_id: int, _at: Vector3) -> void:
	for item: Node3D in get_tree().get_nodes_in_group(LootGlints.GROUP):
		if item.get(&"item_id") == item_id:
			var size: Vector3 = item.get(&"size") if &"size" in item else Vector3.ONE * 0.3
			follow(item, minf(size.x, size.z) * 1.1, size.y * 0.5, WATCH)

## `middle`: izin çıktığı yer, ayağından yukarıda (m).
func follow(what: Node3D, width: float, middle: float, time: float) -> void:
	for flight: Flight in _flights.duplicate():
		if flight.what == what:
			_drop(flight)
	var flight := Flight.new()
	flight.what = what
	flight.last = what.global_position
	flight.middle = middle
	flight.left = time
	flight.trail = _trail(snappedf(clampf(width, 0.12, 0.9), 0.1))
	_flights.append(flight)

func _trail(width: float) -> GPUParticles3D:
	var p := Particles.smoke(26, 0.38, width, SMOKE)
	p.process_material = Particles.keep([&"trail"], func() -> Resource:
		var m: ParticleProcessMaterial = p.process_material
		m.scale_curve = Particles.fading()
		return m)
	p.emitting = false
	p.top_level = true
	add_child(p)
	return p

func _process(delta: float) -> void:
	for flight: Flight in _flights.duplicate():
		flight.left -= delta
		if flight.left <= 0.0 or not is_instance_valid(flight.what) or not flight.what.is_inside_tree():
			_drop(flight)
			continue
		var at := flight.what.global_position
		# Yeri her karede değişmez, fizikle veya ağdan gelir; tek karenin hızı yanıltır.
		flight.speed = lerpf(flight.speed, at.distance_to(flight.last) / delta, 1.0 - exp(-delta * 25.0))
		flight.trail.global_position = at + Vector3.UP * flight.middle
		flight.trail.emitting = flight.speed > FAST
		flight.last = at

## Havadaki izin sönmesi beklenir.
func _drop(flight: Flight) -> void:
	_flights.erase(flight)
	flight.trail.emitting = false
	get_tree().create_timer(flight.trail.lifetime).timeout.connect(flight.trail.queue_free)
