class_name Darts
extends Node3D
## Üsteki dart: çizginin arkasında üç ok alınır, sol tıkla atılır, sonra sıra başkasındadır. Host karar verir;
## okun yolu kapalı bir hesap olduğu için (DartFlight) her makine aynı uçuşu kendi oynatır, durum tek bir listedir ve
## sonradan katılana olduğu gibi gider. Puanları ScoreBoard yazar.

## Her makinede yerel: sıra, puan ya da en iyi el değişti.
signal changed()
## Her makinede yerel: ok saplandı. at okun ucu; tahtanın dışına gidenin puanı 0'dır.
signal stuck(at: Vector3, points: int)

const DARTS := 3
const DART := preload("res://assets/hideout/dart.glb")
const BULL := 50
const BUMP := 0.03            # sn, tahtanın çarpışması yüzünden bu kadar önce başlayabilir
const LINE := 2.37            # m, atış çizgisi; nokta başka söylemiyorsa
const FOOT := 0.15            # m, ayağı çizgiye basan atabilir
const HAND := 0.3             # okun çıktığı yer gözün boyun bu kadarı önünde: dev tahtaya neredeyse uzanır
const REST := 0.6             # sn, iki atış arası
const STUCK_FOR := 1.2        # sn, son ok saplanınca puanı okumaya kalan süre
const WANDER := 1.6           # m, çizginin bu kadar gerisine gidenin sırası biter
const PATIENCE := 45.0        # sn, atmayanın sırası biter
const HIT_STUN := 1.2         # sn, önüne geçen arkadaşın kafasına gelirse
const SIZE := Vector3(0.03, 0.03, 0.2)
const HELD_AT := Vector3(0.2, -0.17, -0.5)     # kendi gözünden elinin yeri
const GRIP := Vector3(0.0, 0.045, -0.16)      # okun ucu, tutan parmakların önünde
const BARREL := Vector3(0.0, 0.045, 0.075)    # parmak uçlarının tuttuğu yer, elin önü +Z iken
const STUCK_SIZE := 2.0      # tahtadaki ok çizgiden görünsün diye uçarken bu kadar büyür
const DROOP := deg_to_rad(15.0)   # saplanınca kuyruğu sarkar, yandan görünür
const QUIVER := deg_to_rad(10.0)  # ve kısa bir an titrer

var hub: Interaction

## Her makinede aynı olan durum.
var thrower := 0
var total := 0                              # sıradakinin bu eldeki puanı
var throws: Array = []                      # tahtada duranlar: [nereden, hız, uçuş süresi, puan, atan]
var best: Dictionary = {}                   # oyuncu -> bu odada en iyi eli; geceler arasında kalır

var _marker: LevelMarker
var _line := LINE
var _darts: Array[Node3D] = []              # throws ile aynı sırada
var _ages: Array[float] = []                # sn, atılalı beri
var _held: Node3D
var _rest := 0.0                            # yalnızca host
var _idle := 0.0

func _ready() -> void:
	EventBus.player_left.connect(func(id: int) -> void:
		best.erase(id)
		if hub.is_host() and thrower == id:
			_end_turn(false))

func clear() -> void:
	if _marker and hub.input.local_body():
		hub.input.rig().sway = Vector2.ZERO
	_marker = null
	_held = null
	for child in get_children():
		child.queue_free()
	_darts.clear()
	_ages.clear()
	thrower = 0
	total = 0
	throws = []

func build(marker: LevelMarker) -> void:
	_marker = marker
	_line = marker.settings.get("line", LINE)
	global_transform = marker.global_transform
	var board := DartBoard.new()
	board.darts = self
	hub.add_thing(&"dart", board)
	board.global_transform = marker.global_transform

## Bu elin saplanmış oklarının puanı; havadaki ok daha sayılmaz.
func landed() -> int:
	var out := 0
	for i in throws.size() if thrower else 0:
		if _ages[i] >= float(throws[i][2]):
			out += int(throws[i][3])
	return out

func darts_left() -> int:
	return DARTS - throws.size() if thrower else 0

## Çizginin arkasında mı, yakınında mı? Noktanın eksenlerinde.
func is_behind_line(body: PlayerBody) -> bool:
	return to_local(body.global_position).z >= _line - FOOT

func is_near(body: PlayerBody, slack := 0.0) -> bool:
	var at := to_local(body.global_position)
	return at.z > 0.0 and at.z < _line + WANDER + slack and absf(at.x) < 1.5 + slack \
			and absf(body.global_position.y - _marker.floor_y) < 1.0

## Elinin titremesi, kamerayı sallar: atılan ok nişan noktasının gösterdiği yere gider.
func sway_of(body: PlayerBody) -> Vector2:
	return DartFlight.sway(body.height, Time.get_ticks_msec() / 1000.0) if _marker and thrower == body.peer_id and darts_left() > 0 \
			else Vector2.ZERO

# --- Host ---

func take(peer_id: int) -> void:
	_idle = 0.0
	_rest = 0.0
	_tell(peer_id, 0, [])

func throw(peer_id: int, look: Vector3) -> void:
	var body := hub.body_of(peer_id)
	if peer_id != thrower or darts_left() == 0 or _rest > 0.0 or not look.is_finite() or look.is_zero_approx() \
			or not is_near(body, InteractTuning.HOST_SLACK) or not is_behind_line(body):
		return
	var way := look.normalized()
	var eye := body.global_position + Vector3.UP * body.eye_height()
	var from := eye + way * _reach(body, eye, way)
	var speed := way * DartFlight.speed(body.height)
	var flight := DartFlight.trace(get_world_3d(), from, speed, [body.get_rid()] as Array[RID])
	var time: float = flight.time
	var points := 0
	var reached := _time_to_board(from, speed)
	if reached <= time + BUMP:
		time = reached
		var at := to_local(DartFlight.position_at(from, speed, time))
		points = DartFace.score(Vector2(at.x, at.y))
	_rest = REST
	_idle = 0.0
	_tell(peer_id, total + points, throws + [[from, speed, time, points, peer_id]])
	var friend := flight.collider as PlayerBody
	if friend and time < reached:
		get_tree().create_timer(time).timeout.connect(hub.pranks.stun.bind(friend.peer_id, peer_id, HIT_STUN))

## Okun tahtanın yüzüne vardığı an; tahtanın dışından geçiyorsa INF. Düşüş dikeydir, duvara yaklaşması hep aynı hızdadır.
func _time_to_board(from: Vector3, speed: Vector3) -> float:
	var closing := -(global_basis.inverse() * speed).z
	var time := to_local(from).z / closing if closing > 0.0 else INF
	if time < 0.0 or is_inf(time):
		return INF
	var at := to_local(DartFlight.position_at(from, speed, time))
	return time if Vector2(at.x, at.y).length() <= DartFace.RIM else INF

## Kolun ucu duvarın içinden çıkmasın.
func _reach(body: PlayerBody, eye: Vector3, way: Vector3) -> float:
	var arm := body.height * HAND
	var query := PhysicsRayQueryParameters3D.create(eye, eye + way * (arm + 0.1), BodyTuning.LAYER_WORLD, [body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return maxf(eye.distance_to(hit.position) - 0.1, 0.0) if hit else arm

func _physics_process(delta: float) -> void:
	if _marker == null or thrower == 0 or not hub.is_host():
		return
	_rest -= delta
	_idle += delta
	var body := hub.body_of(thrower)
	if darts_left() == 0:
		if _idle > float(throws.back()[2]) + STUCK_FOR:
			_end_turn(true)
	elif body == null or _idle > PATIENCE or hub.is_settled(thrower) or not is_near(body, InteractTuning.HOST_SLACK):
		_end_turn(false)

## Üç oku da atılmamış el sayılmaz.
func _end_turn(counts: bool) -> void:
	if counts:
		best[thrower] = maxi(best.get(thrower, 0), total)
	_tell(0, 0, throws)

func _tell(p_thrower: int, p_total: int, p_throws: Array) -> void:
	_sync.rpc(p_thrower, p_total, p_throws, best, false)

func send_to(peer_id: int) -> void:
	if _marker:
		_sync.rpc_id(peer_id, thrower, total, throws, best, true)

# --- Her makinede ---

@rpc("authority", "call_local", "reliable")
func _sync(p_thrower: int, p_total: int, p_throws: Array, p_best: Dictionary, late: bool) -> void:
	best = p_best.duplicate()
	if _marker == null:  # üs burada daha kurulmadı; kurulunca yeniden istenir
		return
	var threw := p_throws.size() > throws.size()
	if p_throws.size() < throws.size():
		_pull_out()
	if p_thrower and p_thrower != thrower:
		if _held:
			_held.queue_free()
		_held = _make_dart(p_thrower)
	thrower = p_thrower
	total = p_total
	throws = p_throws
	while _darts.size() < throws.size():
		_darts.append(_make_dart(throws[_darts.size()][4]))
		_ages.append(INF if late else 0.0)
	if threw and not late:
		var view := hub.items.view_of(thrower)
		if view:
			view.let_go(&"throw")
		hub.play(&"item/pick_wood", throws.back()[0])
	changed.emit()

## Yeni gelen eski okları tahtadan toplar.
func _pull_out() -> void:
	for dart in _darts:
		dart.queue_free()
	_darts.clear()
	_ages.clear()

func _process(delta: float) -> void:
	if _marker == null:
		return
	for i in _darts.size():
		_fly(i, delta)
	_hold_dart()
	var me := hub.input.local_body()
	if me:
		hub.input.rig().sway = sway_of(me)

func _fly(i: int, delta: float) -> void:
	var from: Vector3 = throws[i][0]
	var speed: Vector3 = throws[i][1]
	var end: float = throws[i][2]
	var before := _ages[i]
	_ages[i] = minf(before + delta, INF)
	var at := minf(_ages[i], end)
	var since := clampf(_ages[i] - end, 0.0, 2.0)
	var droop := DROOP * minf(since * 12.0, 1.0) + QUIVER * exp(-since * 7.0) * sin(since * 60.0)
	var way := Basis.looking_at(DartFlight.velocity_at(speed, at)) * Basis(Vector3.RIGHT, droop)
	_darts[i].global_transform = Transform3D(way.scaled_local(Vector3.ONE * lerpf(1.0, STUCK_SIZE, at / end)),
			DartFlight.position_at(from, speed, at))
	if before < end and _ages[i] >= end:
		hub.play(&"item/secure" if int(throws[i][3]) == BULL else &"item/hit_wood", _darts[i].global_position)
		stuck.emit(_darts[i].global_position, int(throws[i][3]))
		changed.emit()

## Sıradakinin elindeki ok; atınca ötekini alması biraz sürer.
func _hold_dart() -> void:
	if _held == null:
		return
	var body := hub.body_of(thrower) if thrower and darts_left() > 0 else null
	_held.visible = body != null and (_ages.is_empty() or _ages.back() > REST * 0.7)
	if not _held.visible:
		return
	var camera := hub.input.camera_of(body)
	var view := hub.items.view_of(thrower)
	var turn := Basis(Vector3.UP, body.rotation.y)
	var seen := Transform3D(turn, body.global_position + turn * Vector3(0.22, body.body_height * 0.6, -0.3))
	if camera:
		seen = camera.global_transform.translated_local(HELD_AT * (view.view_scale() if view else 1.0))
	if view:
		var pinched := HandGrip.new(HandGrip.Kind.TIPS, Transform3D(Basis(Vector3.LEFT, PI * 0.5), BARREL))
		var at := view.hold_item(SIZE, false, Transform3D(seen.basis.rotated(seen.basis.y.normalized(), PI), seen.origin), pinched)
		seen = Transform3D(at.basis.rotated(at.basis.y.normalized(), PI), at.origin)
	_held.global_transform = seen.translated_local(GRIP)

# --- Görünüş ---

## Tüyü atanın renginde. Ucu sıfırda, gövdesi +Z'ye uzanır.
func _make_dart(peer_id: int) -> Node3D:
	var dart: Node3D = DART.instantiate()
	add_child(dart)
	var view := hub.items.view_of(peer_id)
	for mesh: MeshInstance3D in dart.find_children("*", "MeshInstance3D", true, false) if view else []:
		for i in mesh.mesh.get_surface_count():
			var material := mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if material.resource_name == "player_color":
				material = material.duplicate()
				material.albedo_color = view.color
				mesh.set_surface_override_material(i, material)
	return dart
