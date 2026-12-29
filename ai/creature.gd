class_name Creature
extends Node3D
## Bütün canlıların ortak gövdesi: yol bulma, zemine basma, görüş çizgisi, görüntü.
## Başlangıç noktası ayak altı, önü -Z. Kararı yalnızca host verir (`think`); istemcide yeri Creatures yazar.
## Çarpışmayla değil gezinme ağıyla yürür, bu yüzden bir yere takılmaz; oyuncular içinden geçebilir.

var world: Creatures
## Görünen model; animation/ sahnesi hazırsa o, değilse duruş hâlindeki model.
var view: Node3D
## Küçüklerin gezinme ağı ayrıdır; alçak geçitlerden geçerler.
var small := false
## Son travel() hedefe ulaşamadan bittiyse true.
var gave_up := false

var _nav_map: RID
var _path := PackedVector3Array()
var _next := 0
var _path_goal := Vector3.INF
var _repath_left := 0.0
var _speed := 0.0

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	world = p_world
	global_position = marker.global_position
	# Noktanın yönü +Z'dir, gövdenin önü -Z.
	rotation.y = marker.global_rotation.y + PI
	add_to_group(&"creatures")

func use_navigation(map: RID) -> void:
	_nav_map = map

## Host'ta her fizik karesinde, soygun sürerken.
func think(_delta: float) -> void:
	pass

## Host'ta: bir gürültü duyuldu. `heard`, NoiseRules.perceived sonucudur ve 0'dan büyüktür.
func on_noise(_position: Vector3, _heard: float, _kind: EventBus.NoiseKind, _peer_id: int) -> void:
	pass

## Tuttuğu oyuncuyu bırakır. Host, soygun bitince hepsini çağırır.
func let_go() -> void:
	pass

## Görüntüye bir hareket oynatır (look_at_point, pounce, peek, catch_player). Görüntü bilmiyorsa atlanır.
func play(gesture: StringName, args: Array) -> void:
	if view and view.has_method(gesture):
		view.callv(gesture, args)

func _add_view(scene_path: String, fallback_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		view = (load(scene_path) as PackedScene).instantiate()
	else:
		view = (load(fallback_path) as PackedScene).instantiate()
		view.rotation.y = PI  # modellerin önü +Z

# --- Yürüme ---

## Hedefe doğru bir adım atar. Vardıysa veya daha fazla yaklaşılamıyorsa true döner.
func travel(to: Vector3, speed: float, delta: float, stop_at := 0.15) -> bool:
	_repath_left -= delta
	var drift := to.distance_to(_path_goal)
	# Yolu bitmişse yeni hedef yakın da olsa bekletilmez; yoksa yürümeden "vardım" derdi.
	if drift > 2.0 or (drift > CreatureTuning.REPATH_DISTANCE and (_repath_left <= 0.0 or _next >= _path.size())):
		_plan(to)
		drift = 0.0
	gave_up = false
	if flat_distance(to) <= stop_at and absf(to.y - global_position.y) < 1.0:
		_speed = 0.0
		_next = _path.size()
		return true
	_speed = move_toward(_speed, speed, CreatureTuning.ACCEL * delta)
	var step := _speed * _turn_slowdown() * delta
	while step > 0.0 and _next < _path.size():
		var gap := _path[_next] - global_position
		gap.y = 0.0
		if gap.length() > step:
			global_position += gap.normalized() * step
			face(_path[_next], delta)
			break
		global_position += gap
		step -= gap.length()
		_next += 1
	_settle(delta)
	if _next < _path.size() or drift > CreatureTuning.REPATH_DISTANCE:
		return false  # eski hedefin yolu bittiyse yenisi sonraki adımda sorulur
	_speed = 0.0
	gave_up = flat_distance(to) > CreatureTuning.UNREACHABLE_GAP
	return true

func halt(delta: float) -> void:
	_speed = 0.0
	_settle(delta)

func forget_path() -> void:
	_path_goal = Vector3.INF

## Bir noktaya döner; dönüş bittiyse true.
func face(point: Vector3, delta: float) -> bool:
	var to := point - global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return true
	return turn_to(atan2(-to.x, -to.z), delta)

func turn_to(yaw: float, delta: float) -> bool:
	rotation.y = rotate_toward(rotation.y, yaw, deg_to_rad(CreatureTuning.TURN_RATE) * delta)
	return absf(angle_difference(rotation.y, yaw)) < 0.02

func flat_distance(to: Vector3) -> float:
	return Vector2(to.x - global_position.x, to.z - global_position.z).length()

## Yürünecek yolun uzunluğu; gidilemiyorsa INF.
func path_length(to: Vector3) -> float:
	var path := route(to)
	if path.is_empty() or Vector2(path[-1].x - to.x, path[-1].z - to.z).length() > CreatureTuning.UNREACHABLE_GAP:
		return INF
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	return total

func route(to: Vector3) -> PackedVector3Array:
	return NavigationServer3D.map_get_path(_nav_map, global_position, to, true)

## O noktada durulabilir mi: gezinme ağının üstünde veya hemen yanında.
func can_stand(at: Vector3) -> bool:
	var near := NavigationServer3D.map_get_closest_point(_nav_map, at)
	return Vector2(near.x - at.x, near.z - at.z).length() < 0.3 and absf(near.y - at.y) < 1.0

func _plan(to: Vector3) -> void:
	_path = route(to)
	_path_goal = to
	_next = 1
	_repath_left = CreatureTuning.REPATH_TIME

## Arkasındaki hedefe tam hızla kayarak değil, dönerek gider.
func _turn_slowdown() -> float:
	if _next >= _path.size():
		return 1.0
	var to := _path[_next] - global_position
	if Vector2(to.x, to.z).length() < 0.3:
		return 1.0
	var off := absf(angle_difference(rotation.y, atan2(-to.x, -to.z)))
	return clampf(1.2 - off / PI, 0.25, 1.0)

## Gezinme ağı yerden biraz yukarıda çıkabilir; ayak gerçek zemine basar.
func _settle(delta: float) -> void:
	var from := global_position + Vector3.UP * CreatureTuning.STEP_UP
	var ray := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(ray)
	var floor_y: float = hit.position.y if hit else global_position.y - 1.0
	global_position.y = move_toward(global_position.y, floor_y, CreatureTuning.FALL_SPEED * delta)

# --- Görme ---

## Arada duvar, mobilya veya kapalı kapı yoksa true.
func clear_line(from: Vector3, to: Vector3) -> bool:
	var ray := PhysicsRayQueryParameters3D.create(from, to, CreatureTuning.SIGHT_MASK)
	return get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

## Önüne göre açının büyüklüğü, derece.
func angle_to(point: Vector3) -> float:
	var to := point - global_position
	return rad_to_deg(absf(angle_difference(rotation.y, atan2(-to.x, -to.z))))
