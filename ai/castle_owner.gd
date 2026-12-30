class_name CastleOwner
extends Creature
## Şato sahibi. Sayaç dolunca uyanır, sesin geldiği yerden başlayarak odaları arar, gördüğünü kovalar.
## Saklanıp nefesini tutanı bulamaz. Bulduğu durumlar: girerken gördü, içeride konuştu ya da dibinde nefes aldı,
## kapağı araladı, perdenin altından ayağı göründü, kovalamadan kaçarken en yakındaki dolaba girdi.
## Süresi dolunca yatağına döner; bu gece üçüncü kez uyandırıldıysa dönmez. Kafasına eşya yiyince yere oturur; her
## kalkışında daha hızlıdır. Gecede bir iki kez kendiliğinden kalkıp birkaç odayı dolaşır (stroll).

const State := EventBus.OwnerState
const VIEW := "res://animation/owner_view.tscn"
const MODEL := "res://assets/characters/owner.glb"
const CURTAIN := &"curtain"

## Ararken sıradaki işi.
enum Step { RISE, GO, LOOK, PEEK, GRAB }

var state := State.SLEEPING

var _bed: Vector3
var _bed_yaw: float
var _step := Step.RISE
var _step_left := 0.0
var _time_left := 0.0           # aramanın kalan süresi
var _goal: Vector3
var _hurry := false
var _spot := -1                 # varınca açacağı saklanma yeri
var _spot_known := false        # içinde birinin olduğunu biliyor; süre bitse de bakar
var _checking := 0              # başında durduğu yerde ne yaptı: HideSpot.HANDLE, OPENED
var _slams := 0                 # bu uyanışında yüzüne kaç kapak çarptı
var _visited: Dictionary[int, bool] = {}
var _clue := 0.0                # peşinde olduğu sesin önemi
var _loudest := 0.0             # uyurken duyduğu son belirgin ses; uyanınca oraya gider
var _loudest_at: Vector3
var _look_yaw := 0.0
var _notice: Dictionary[int, float] = {}  # oyuncu -> 0-1 fark etme
var _seen_ago: Dictionary[int, float] = {}
var _suspect_at := Vector3.INF  # emin olmadan önce durup baktığı yer; yoksa INF
var _target := 0
var _last_known: Vector3
var _returning_for := 0.0
var _cornered := 0.0            # yanına gidemediği hırsıza bu kadar süredir bakıyor
var _surprise := 0.0            # hırsızı yeni gördü; koşmadan önce bu kadar daha durup onu gösterir
var _warmth := 0.0              # 0-1, kovaladıkça ısınıp hızlanır, durunca soğur
var _dazed := 0.0               # bu kadar daha sersem: görmez, duymaz, kıpırdamaz
var _daze_rest := 0.0           # kalktıktan sonra bu kadar süre eşya onu sersemletmez
var _dazes := 0                 # bu uyanışında kaç kez sersemledi
var _rousing := 0.0             # uyurken kafasına eşya geldi, bu kadar sonra uyanır
var _solid := StaticBody3D.new()  # fırlatılan eşyanın çarptığı gövde; yatarken yatağın üstündedir
var _lying: Transform3D
var _strolling := false         # kendiliğinden kalktı, kimseyi aramıyor
var _stops: Array[Vector3] = [] # gezintide daha uğrayacağı yerler
var _sleepless := false         # soygun bitene kadar yatağına dönmez
var _shoved_to := Vector3.INF   # yüzüne kapak çarpınca sendelediği yer
var _slammer := 0               # kapağı çarpan; ayılınca peşine düşer
var _random := RandomNumberGenerator.new()

func setup(p_world: Creatures, marker: LevelMarker) -> void:
	super(p_world, marker)
	_bed = marker.global_position
	_bed_yaw = rotation.y
	_loudest_at = _bed
	add_to_group(&"castle_owner")
	_add_view(VIEW, MODEL)
	add_child(view)
	_add_solid(marker.model)

func _add_solid(bed: Node3D) -> void:
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	shape.shape.radius = CreatureTuning.OWNER_GIRTH
	shape.shape.height = CreatureTuning.OWNER_TALL
	_solid.collision_layer = BodyTuning.LAYER_CREATURE
	_solid.collision_mask = 0
	_solid.add_child(shape)
	add_child(_solid)
	var along_bed := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), CreatureTuning.OWNER_LIES_AT)
	_lying = bed.global_transform.orthonormalized() * along_bed if bed else _upright()
	_solid.global_transform = _lying

## Eşya yiyen yerde oturur; gövdenin fazlası yerin altında kalır. Kapağı yiyen ayakta sendeler.
func _upright() -> Transform3D:
	var top := CreatureTuning.OWNER_SITS_TALL if daze_left() > 0.0 else CreatureTuning.OWNER_TALL
	return Transform3D(Basis.IDENTITY, global_position + Vector3.UP * (top - CreatureTuning.OWNER_TALL * 0.5))

func use_random_seed(value: int) -> void:
	_random.seed = value

## Gürültü sayacı doldu. Gezinirken dolduysa olduğu yerden aramaya başlar.
func wake() -> void:
	if state == State.SLEEPING:
		_get_up()
	elif not _strolling:
		return
	_alarm()
	_set_state(State.SEARCHING)

## Kendiliğinden kalkıp birkaç odayı dolaşır, sonra yatağına döner. Dolaplara bakmaz; ama gördüğünü kovalar,
## duyduğuna gider ve o zaman uyandırılmış sayılır.
func stroll() -> void:
	if state != State.SLEEPING or _rousing > 0.0:
		return
	_stops = _pick_stops()
	if _stops.is_empty():
		return
	_get_up()
	_strolling = true
	_returning_for = 0.0
	forget_path()
	_set_state(State.RETURNING)

## Uykusu kaçtı: soygun bitene kadar arar.
func stay_up() -> void:
	_sleepless = true
	_time_left = INF

## Artık hırsız arıyor; işe duyduğu son belirgin sesten başlar.
func _alarm() -> void:
	_strolling = false
	_stops.clear()
	_time_left = INF if _sleepless else Tuning.OWNER_SEARCH_TIME
	_goal = _loudest_at
	_hurry = true
	if _step != Step.RISE:
		_begin(Step.GO)

## Yatağından kalkar; önceki uyanışından bir şey kalmaz.
func _get_up() -> void:
	_visited.clear()
	_notice.clear()
	_seen_ago.clear()
	_clue = 0.0
	_leave_spot()
	_slams = 0
	_slammer = 0
	_dazed = 0.0
	_daze_rest = 0.0
	_dazes = 0
	_warmth = 0.0
	_rousing = 0.0
	_begin(Step.RISE, CreatureTuning.OWNER_WAKE_TIME)

func think(delta: float) -> void:
	_solid.global_transform = _lying if state == State.SLEEPING else _upright()
	if _dazed > 0.0:
		_dazed -= delta
		halt(delta)
		if _slammer:
			_stagger(delta)
		return
	_clue = maxf(_clue - CreatureTuning.OWNER_CLUE_FADE * delta, 0.0)
	_loudest = maxf(_loudest - CreatureTuning.OWNER_CLUE_FADE * delta, 0.0)
	if state == State.SLEEPING:
		halt(delta)
		if _rousing > 0.0:
			_rousing -= delta
			if _rousing <= 0.0:
				wake()
		return
	_daze_rest = maxf(_daze_rest - delta, 0.0)
	var running := state == State.CHASING and _surprise <= 0.0
	_warmth = move_toward(_warmth, 1.0 if running else 0.0, delta * _temper() / CreatureTuning.OWNER_WARM_UP)
	var rising := state != State.CHASING and _step == Step.RISE
	var busy := rising or (state == State.SEARCHING and _step == Step.GRAB)
	_suspect_at = Vector3.INF
	if not rising:
		_watch(delta)
	if not busy and state != State.CHASING:
		var thief := _noticed()
		if thief:
			_start_chase(thief)
		else:
			_watch_hidden(delta)
	match state:
		State.SEARCHING: _search(delta)
		State.CHASING: _chase(delta)
		State.RETURNING: _return(delta)

func _set_state(value: State) -> void:
	if state != value:
		state = value
		EventBus.owner_state_changed.emit(state)

func _begin(step: Step, time := 0.0) -> void:
	_step = step
	_step_left = time
	_look_yaw = rotation.y

# --- Duyma ---

func on_noise(at: Vector3, heard: float, kind: EventBus.NoiseKind, peer_id: int) -> void:
	if _dazed > 0.0 or world.thieves.jailed.has(peer_id):
		return
	match state:
		State.SLEEPING:
			if heard >= _loudest:
				_loudest = heard
				_loudest_at = at
		State.RETURNING:
			if _strolling:
				_overhear(at, heard, kind)
		State.SEARCHING:
			_follow_sound(at, heard, peer_id)
		State.CHASING:
			if peer_id != _target:
				return
			if world.thieves.hidden.has(peer_id):
				_follow_hidden_voice(heard, peer_id)
			elif heard >= CreatureTuning.OWNER_HEAR_CHASE:
				_last_known = at

## Gezinirken duyduğu: belirginse alarma geçer. Hafifse ve evin kendi sesiyse (guguk, tablo) yalnızca o yana bakar.
func _overhear(at: Vector3, heard: float, kind: EventBus.NoiseKind) -> void:
	if heard >= _loudest:
		_loudest = heard
		_loudest_at = at
	if _step == Step.RISE or heard < CreatureTuning.OWNER_HEAR_MIN:
		return
	if heard >= CreatureTuning.OWNER_HEAR_SURE and kind != EventBus.NoiseKind.OBSTACLE:
		_loudest_at = at
		wake()
	elif heard > _clue:
		_clue = heard
		world.gesture(self, &"look_at_point", [at])

func _follow_sound(at: Vector3, heard: float, peer_id: int) -> void:
	if _step == Step.GRAB or heard < CreatureTuning.OWNER_HEAR_MIN:
		return
	if world.thieves.hidden.has(peer_id) and _follow_hidden_voice(heard, peer_id):
		return
	if _spot_known or heard <= _clue:
		return
	_clue = heard
	_goal = at
	_hurry = true
	_leave_spot()
	world.gesture(self, &"look_at_point", [at])
	if _step != Step.RISE:
		_begin(Step.GO)

## Yakından duyduysa hangi dolapta olduğunu bilir.
func _follow_hidden_voice(heard: float, peer_id: int) -> bool:
	if heard < CreatureTuning.OWNER_HEAR_SURE:
		return false
	_go_to_spot(world.thieves.hidden[peer_id], true)
	return true

# --- Sersemleme ---

## Fırlatılan eşya çarptı. Uyuyorsa uyanır; uyanıksa yere oturur, kalkınca eşyanın geldiği yere koşar.
## Kalktıktan hemen sonra gelen eşya onu durdurmaz ve kovaladığından ayırmaz.
func on_struck(from: Vector3) -> void:
	world.gesture(self, &"struck")
	if state == State.SLEEPING:
		_loudest_at = from
		_loudest = CreatureTuning.OWNER_STRUCK_CLUE
		_rousing = CreatureTuning.OWNER_ROUSE_TIME
		return
	if _step == Step.RISE and state != State.CHASING:
		if _strolling:
			_alarm()
			_set_state(State.SEARCHING)
		_goal = from
		return
	if _daze_rest <= 0.0:
		_daze(CreatureTuning.OWNER_DAZE_TIME)
		world.gesture(self, &"dazed", [_dazed])
	elif state == State.CHASING or (state == State.SEARCHING and _step == Step.GRAB):
		return
	if _strolling:
		_alarm()
	_time_left = maxf(_time_left, CreatureTuning.OWNER_LAST_MINUTE)
	_clue = CreatureTuning.OWNER_STRUCK_CLUE
	_goal = from
	_hurry = true
	_leave_spot()
	_begin(Step.GO)
	_set_state(State.SEARCHING)

## Açmak üzere olduğu kapak yüzüne çarptı: geri sendeler, ayılınca kaçanın peşine düşer.
func on_slammed(spot_id: int, peer_id: int) -> void:
	if spot_id != _spot or _step != Step.PEEK:
		return
	_slams += 1
	world.gesture(self, &"slammed")
	_daze(CreatureTuning.OWNER_SLAM_DAZE)
	_slammer = peer_id
	var back := world.hide_marker(spot_id).global_basis.z * CreatureTuning.OWNER_SLAM_PUSH
	_shoved_to = NavigationServer3D.map_get_closest_point(get_world_3d().navigation_map, global_position + back)
	_leave_spot()
	_begin(Step.LOOK, CreatureTuning.OWNER_LOOK_TIME)

func _daze(seconds: float) -> void:
	_dazed = seconds
	_daze_rest = CreatureTuning.OWNER_DAZE_REST
	_dazes += 1
	_warmth = 0.0
	_notice.clear()

## Yerde daha kaç saniye oturacak; ayaktaysa 0.
func daze_left() -> float:
	return maxf(_dazed, 0.0) if _slammer == 0 else 0.0

## Her sersemleyişten sonra bu kat hızlıdır. Yatağına dönünce yatışır.
func _temper() -> float:
	return 1.0 + CreatureTuning.OWNER_TEMPER * mini(_dazes, CreatureTuning.OWNER_TEMPER_MAX)

## Kapağı yiyince geri sendeler. Kaçanın yalnızca ilk adımlarını görür; ayılınca oraya koşar.
func _stagger(delta: float) -> void:
	global_position = global_position.move_toward(_shoved_to, CreatureTuning.OWNER_SLAM_PUSH / 0.25 * delta)
	var body := world.thieves.body_of(_slammer)
	if body and world.thieves.is_loose(_slammer) and _dazed > CreatureTuning.OWNER_SLAM_DAZE - CreatureTuning.OWNER_SLAM_GLIMPSE:
		_last_known = body.global_position
	if _dazed > 0.0:
		return
	var fled_to := _last_known
	var who := _slammer
	_slammer = 0
	if body == null or world.thieves.jailed.has(who):
		_begin(Step.LOOK, CreatureTuning.OWNER_LOOK_TIME)
		return
	_start_chase(who)
	_last_known = fled_to
	_seen_ago[who] = INF

# --- Görme ---

func _eye() -> Vector3:
	return global_position + Vector3.UP * CreatureTuning.OWNER_EYE

## Kısa boylu ve çömelen daha yakından fark edilir; uzunun başı mobilyanın üstünden de görünür.
static func sight_range(body_height: float) -> float:
	var reach := remap(minf(body_height, Tuning.HEIGHT_TALL), Tuning.HEIGHT_SMALL, Tuning.HEIGHT_TALL, CreatureTuning.OWNER_SIGHT[0], CreatureTuning.OWNER_SIGHT[1])
	return maxf(reach, CreatureTuning.OWNER_SIGHT_MIN)

## Işıklar sönükken yalnızca feneri kadar uzağı seçer.
func _sight(body: PlayerBody) -> float:
	var reach := sight_range(body.body_height)
	return maxf(reach * CastleTuning.BLACKOUT_SIGHT, CastleTuning.BLACKOUT_SIGHT_MIN) if world.dark else reach

func can_see(body: PlayerBody) -> bool:
	var at := body.global_position
	var distance := global_position.distance_to(at)
	if distance > _sight(body):
		return false
	var half_fov := CreatureTuning.OWNER_CHASE_HALF_FOV if state == State.CHASING else CreatureTuning.OWNER_HALF_FOV
	if distance > CreatureTuning.OWNER_FEEL_RANGE and angle_to(at) > half_fov:
		return false
	# Devin başı ve gövdesinin ortası kapının üstünde kalabilir; göz hizasındaki bacağı da görünür.
	return clear_line(_eye(), at + Vector3.UP * (body.body_height - 0.12)) \
			or clear_line(_eye(), at + Vector3.UP * body.body_height * 0.5) \
			or clear_line(_eye(), at + Vector3.UP * minf(body.body_height * 0.5, CreatureTuning.OWNER_EYE))

## Gördüklerini yavaş yavaş fark eder: yakındakini hemen, uzaktakini bir saniyede.
func _watch(delta: float) -> void:
	for id: int in _seen_ago:
		_seen_ago[id] += delta
	for body in world.thieves.loose():
		var id := body.peer_id
		var so_far: float = _notice.get(id, 0.0)
		if not can_see(body):
			_notice[id] = maxf(so_far - CreatureTuning.OWNER_NOTICE_FADE * delta, 0.0)
			continue
		_seen_ago[id] = 0.0
		var far := clampf(inverse_lerp(2.0, _sight(body), global_position.distance_to(body.global_position)), 0.0, 1.0)
		_notice[id] = minf(so_far + delta / lerpf(CreatureTuning.OWNER_NOTICE_TIME[0], CreatureTuning.OWNER_NOTICE_TIME[1], far), 1.0)
		_suspect(so_far, _notice[id], body.global_position)

func _noticed() -> int:
	for body in world.thieves.loose():
		if _notice.get(body.peer_id, 0.0) >= 1.0:
			return body.peer_id
	return 0

## Emin değilse adımını kesip oraya bakar.
func _suspect(before: float, now: float, at: Vector3) -> void:
	if now < CreatureTuning.OWNER_SUSPECT_AT:
		return
	_suspect_at = at
	if before < CreatureTuning.OWNER_SUSPECT_AT:
		world.gesture(self, &"look_at_point", [at])

## Saklananı ele veren bir şey varsa yavaş yavaş fark eder.
func _watch_hidden(delta: float) -> void:
	if _spot_known:
		return
	for id in world.thieves.hidden:
		var marker := world.hide_marker(world.thieves.hidden[id])
		if marker == null:
			continue
		var so_far: float = _notice.get(id, 0.0)
		var time := _time_to_find(marker)
		if time == INF:
			_notice[id] = maxf(so_far - CreatureTuning.OWNER_NOTICE_FADE * delta, 0.0)
			continue
		_notice[id] = so_far + delta / time
		_suspect(so_far, _notice[id], marker.global_position)
		if _notice[id] >= 1.0:
			_go_to_spot(marker.id, true)
			return

## Oradakini kaç saniyede bulur? Perdenin altındaki ayakları ve aralık kapağın ardını görür,
## dibindeki nefesi duyar. Hiçbiri yoksa INF.
func _time_to_find(marker: LevelMarker) -> float:
	var out := marker.global_basis.z
	var feet := marker.global_position + out * 0.4 + Vector3.UP * 0.1
	var gap := marker.global_position + out * 0.8 + Vector3.UP * (0.8 if marker.tag == &"chest" else 1.4)
	var state: int = world.thieves.spot_state.get(marker.id, 0)
	var distance := global_position.distance_to(feet)
	var time := INF
	if marker.tag == CURTAIN and distance <= CreatureTuning.OWNER_CURTAIN_RANGE and _notices_place(feet):
		time = CreatureTuning.OWNER_CURTAIN_TIME
	if state & HideSpot.AJAR and distance <= CreatureTuning.OWNER_AJAR_RANGE \
			and out.dot(global_position - marker.global_position) > 0.0 and _notices_place(gap):
		var far := distance / CreatureTuning.OWNER_AJAR_RANGE
		time = minf(time, lerpf(CreatureTuning.OWNER_AJAR_TIME[0], CreatureTuning.OWNER_AJAR_TIME[1], far))
	if not state & HideSpot.HOLDING and distance <= CreatureTuning.OWNER_BREATH_RANGE and clear_line(_eye(), gap):
		time = minf(time, CreatureTuning.OWNER_BREATH_TIME[1 if state & HideSpot.WINDED else 0])
	return time

func _notices_place(at: Vector3) -> bool:
	return angle_to(at) <= CreatureTuning.OWNER_HALF_FOV and clear_line(_eye(), at)

# --- Arama ---

func _search(delta: float) -> void:
	_time_left -= delta
	_step_left -= delta
	match _step:
		Step.RISE:
			halt(delta)
			if _step_left <= 0.0:
				if flat_distance(_goal) < 1.0:
					_choose_next()  # sesin yerini bilmiyor; yatağının başında oyalanmaz
				else:
					_begin(Step.GO)
		Step.GO:
			if _time_left <= 0.0 and not _spot_known:
				_start_return()
				return
			if _suspect_at != Vector3.INF:
				halt(delta)
				face(_suspect_at, delta)
			elif travel(_goal, (CreatureTuning.OWNER_HURRY_SPEED if _hurry else CreatureTuning.OWNER_WALK_SPEED) * _temper(), delta):
				_arrive()
		Step.LOOK:
			halt(delta)
			if _suspect_at != Vector3.INF:
				face(_suspect_at, delta)
			else:
				_look_around(delta)
			if _step_left <= 0.0:
				_choose_next()
		Step.PEEK:
			halt(delta)
			var marker := world.hide_marker(_spot)
			face(marker.global_position, delta)
			var pause := CreatureTuning.OWNER_HANDLE_TIME[mini(_slams, CreatureTuning.OWNER_HANDLE_TIME.size() - 1)]
			if _checking == HideSpot.HANDLE and _step_left <= CreatureTuning.OWNER_PEEK_TIME - pause:
				_check(HideSpot.OPENED)
			if _step_left <= 0.0:
				_finish_peek()
		Step.GRAB:
			halt(delta)
			if _step_left <= 0.0:
				_choose_next()

func _look_around(delta: float) -> void:
	var swing := sin((1.0 - _step_left / CreatureTuning.OWNER_LOOK_TIME) * TAU)
	turn_to(_look_yaw + deg_to_rad(CreatureTuning.OWNER_LOOK_SWING) * swing, delta * 0.4)

func _arrive() -> void:
	_clue = 0.0
	if _spot >= 0 and not gave_up:
		world.gesture(self, &"peek", [world.hide_marker(_spot).tag])
		_check(HideSpot.HANDLE)
		_begin(Step.PEEK, CreatureTuning.OWNER_PEEK_TIME)
		return
	_leave_spot()
	# Sesin geldiği yer bir devriye noktasının dibindeyse aynı yere bir daha bakmaz.
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		if flat_distance(marker.global_position) < CreatureTuning.OWNER_LOOKED_AROUND:
			_visited[marker.id] = true
	_begin(Step.LOOK, CreatureTuning.OWNER_LOOK_TIME)

func _finish_peek() -> void:
	var found := world.thieves.inside(_spot)
	_leave_spot()
	if found:
		_grab(found)
	else:
		_choose_next()

func _check(what: int) -> void:
	_checking = what
	EventBus.hide_spot_checked.emit(_spot, what)

## Baktığı ya da bakmaya gittiği yeri bırakır; açtığı kapak kapanır.
func _leave_spot() -> void:
	if _checking:
		_check(0)
	_spot = -1
	_spot_known = false

## Sıradaki yer: bazen bu odadaki boş bir dolap, yoksa en yakın bakılmamış devriye noktası.
func _choose_next() -> void:
	_hurry = false
	if _time_left <= 0.0:
		_start_return()
		return
	if _step == Step.LOOK and _random.randf() < CreatureTuning.OWNER_PEEK_CHANCE:
		var decoy := _empty_spot_here()
		if decoy:
			_go_to_spot(decoy.id, false)
			return
	var next := _next_patrol()
	if next == null:
		_visited.clear()
		next = _next_patrol()
	if next == null:
		_start_return()
		return
	_visited[next.id] = true
	_goal = next.global_position
	_begin(Step.GO)

func _next_patrol() -> LevelMarker:
	var best: LevelMarker = null
	var best_length := INF
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		if _visited.has(marker.id):
			continue
		var length := path_length(marker.global_position)
		if length < best_length:
			best = marker
			best_length = length
	return best

func _empty_spot_here() -> LevelMarker:
	var room := world.level.room_at(global_position)
	var empty := world.level.markers(LevelMarker.Kind.HIDE).filter(func(m: LevelMarker) -> bool:
		return m.room == room and world.thieves.inside(m.id) == 0)
	return empty[_random.randi_range(0, empty.size() - 1)] if empty else null

func _go_to_spot(spot_id: int, known: bool) -> void:
	var marker := world.hide_marker(spot_id)
	if marker == null:
		return
	if _strolling:
		_alarm()
	_leave_spot()
	_spot = spot_id
	_spot_known = known
	_hurry = known
	_goal = marker.global_position + marker.global_basis.z * _spot_depth(marker.tag)
	if known:
		world.gesture(self, &"look_at_point", [marker.global_position])
	_begin(Step.GO)
	_set_state(State.SEARCHING)

## Açmak için önünde durduğu uzaklık; yatak ötekilerden derindir.
static func _spot_depth(tag: StringName) -> float:
	return 1.8 if tag == &"bed" else 1.1

# --- Kovalama ---

func _start_chase(peer_id: int) -> void:
	if _strolling:
		_alarm()
	_target = peer_id
	_cornered = 0.0
	# Köşede bir an gözden kaybettiğine yeniden şaşırmaz.
	_surprise = CreatureTuning.OWNER_SURPRISE_TIME if _warmth <= 0.0 else 0.0
	_last_known = world.thieves.body_of(peer_id).global_position
	_leave_spot()
	_clue = 0.0
	world.gesture(self, &"look_at_point", [_last_known])
	_set_state(State.CHASING)

func _chase(delta: float) -> void:
	_time_left -= delta
	var body := world.thieves.body_of(_target)
	var unseen: float = _seen_ago.get(_target, INF)
	if body == null or world.thieves.jailed.has(_target):
		_lose()
		return
	if world.thieves.hidden.has(_target):
		_lose_to_hiding(unseen)
		return
	var closer := _closer_visible(body)
	if closer:
		_target = closer
		return
	if unseen <= CreatureTuning.OWNER_LOSE_TIME:
		_last_known = body.global_position
	if _surprise > 0.0:
		_surprise -= delta
		halt(delta)
		face(_last_known, delta)
		return
	var arrived := travel(_last_known, _chase_speed(body), delta, 0.3)
	# Gezinme ağının dışında duran (yatağın arkasındaki cüce) güvende olmasın, oyun da orada takılmasın.
	var cornered := arrived and unseen == 0.0 and flat_distance(body.global_position) <= CreatureTuning.OWNER_CORNER_RANGE \
			and absf(body.global_position.y - global_position.y) <= CreatureTuning.OWNER_GRAB_HEIGHT
	_cornered = _cornered + delta if cornered else 0.0
	if _can_grab(body, arrived) or _cornered >= CreatureTuning.OWNER_CORNER_TIME:
		_grab(_target)
	elif arrived and unseen > CreatureTuning.OWNER_LOSE_TIME:
		_lose()

## Hırsızın koşabileceğinden biraz hızlıdır: boyu ve yükü onu yavaşlatıyorsa sahip de yavaşlar.
## Kovalamanın başında ağırdır, koştukça ısınır.
func _chase_speed(body: PlayerBody) -> float:
	var theirs := MovementRules.top_speed(MovementRules.Gait.RUN, body.height, body.carried_mass)
	var slowest := CreatureTuning.OWNER_HURRY_SPEED
	var fastest := clampf(theirs + CreatureTuning.OWNER_CHASE_EDGE, slowest, CreatureTuning.OWNER_CHASE_MAX)
	return lerpf(slowest, fastest, _warmth) * _temper()

## Yanından geçen başka hırsızı görmezden gelmez.
func _closer_visible(current: PlayerBody) -> int:
	var half := global_position.distance_to(current.global_position) * 0.5
	for body in world.thieves.loose():
		if body.peer_id != _target and _seen_ago.get(body.peer_id, INF) == 0.0 \
				and _notice.get(body.peer_id, 0.0) >= 1.0 and global_position.distance_to(body.global_position) < half:
			return body.peer_id
	return 0

## arrived: daha fazla yaklaşamıyor. O zaman eğilip mobilyanın altına da uzanır.
func _can_grab(body: PlayerBody, arrived: bool) -> bool:
	var at := body.global_position
	var middle := at + Vector3.UP * minf(body.body_height * 0.5, CreatureTuning.OWNER_EYE)
	if flat_distance(at) > (CreatureTuning.OWNER_GRAB_STRETCH if arrived else CreatureTuning.OWNER_GRAB_RANGE) \
			or absf(at.y - global_position.y) > CreatureTuning.OWNER_GRAB_HEIGHT:
		return false
	return clear_line(_eye(), middle) \
			or (arrived and clear_line(global_position + Vector3.UP * CreatureTuning.OWNER_BENT_EYE, middle))

func _lose_to_hiding(unseen: float) -> void:
	var spot := world.thieves.hidden[_target]
	_time_left = maxf(_time_left, CreatureTuning.OWNER_LAST_MINUTE)
	if unseen <= CreatureTuning.OWNER_SAW_HIDING:
		_go_to_spot(spot, true)
	else:
		_lose()

## Kaybettiği yere gider; dibinde bir saklanma yeri varsa mutlaka açar.
func _lose() -> void:
	_target = 0
	_notice.clear()
	_time_left = maxf(_time_left, CreatureTuning.OWNER_LAST_MINUTE)
	var near := _spot_near(_last_known)
	if near:
		_go_to_spot(near.id, true)
		return
	_goal = _last_known
	_hurry = true
	_begin(Step.GO)
	_set_state(State.SEARCHING)

func _spot_near(at: Vector3) -> LevelMarker:
	var best: LevelMarker = null
	var best_distance := CreatureTuning.OWNER_NEAR_SPOT
	for marker in world.level.markers(LevelMarker.Kind.HIDE):
		var front := marker.global_position + marker.global_basis.z * 0.6
		if front.distance_to(at) < best_distance and clear_line(at + Vector3.UP * 0.5, front + Vector3.UP * 0.5):
			best = marker
			best_distance = front.distance_to(at)
	return best

func _grab(peer_id: int) -> void:
	_target = 0
	_notice.erase(peer_id)
	_time_left = maxf(_time_left, CreatureTuning.OWNER_LAST_MINUTE)
	world.gesture(self, &"catch_player", [peer_id])
	_begin(Step.GRAB, CreatureTuning.OWNER_GRAB_TIME)
	_set_state(State.SEARCHING)
	# En son: herkes yakalandıysa gün burada biter.
	EventBus.player_caught.emit(peer_id)

# --- Dönüş ---

func _start_return() -> void:
	_returning_for = 0.0
	_leave_spot()
	forget_path()
	_begin(Step.GO)
	_set_state(State.RETURNING)

func _return(delta: float) -> void:
	if _suspect_at != Vector3.INF:
		_returning_for += delta
		halt(delta)
		face(_suspect_at, delta)
		return
	if _stops or _step != Step.GO:
		_wander(delta)
		return
	_returning_for += delta
	var arrived := travel(_bed, CreatureTuning.OWNER_RETURN_SPEED, delta)
	if _returning_for > CreatureTuning.OWNER_LOST_LIMIT:
		# Sahip uyumadan sayaç sıfırlanmaz; oyun burada takılmasın.
		global_position = _bed
		gave_up = false
		arrived = true
	if arrived and not gave_up and turn_to(_bed_yaw, delta):
		_loudest = 0.0
		_loudest_at = _bed
		_strolling = false
		_set_state(State.SLEEPING)

# --- Gezinti ---

## Yavaş yavaş dolaşır, vardığı odada sağa sola bakar.
func _wander(delta: float) -> void:
	_step_left -= delta
	if _step == Step.GO:
		if travel(_stops[0], CreatureTuning.OWNER_STROLL_SPEED, delta):
			_stops.pop_front()
			_begin(Step.LOOK, CreatureTuning.OWNER_LOOK_TIME)
		return
	halt(delta)
	if _step == Step.LOOK:
		_look_around(delta)
	if _step_left <= 0.0:
		_begin(Step.GO)

## Çok uzak olmayan bir oda, sonra ona en yakın olanlar. Üst kattaki yakın sayılmaz: oraya merdivenden dolaşılır.
func _pick_stops() -> Array[Vector3]:
	var places: Array[Vector3] = []
	for marker in world.level.markers(LevelMarker.Kind.PATROL):
		var length := path_length(marker.global_position)
		if length >= CreatureTuning.OWNER_STROLL_NEAR and length <= CreatureTuning.OWNER_STROLL_FAR:
			places.append(marker.global_position)
	var stops: Array[Vector3] = []
	while places and stops.size() < CreatureTuning.OWNER_STROLL_STOPS:
		var next := _random.randi_range(0, places.size() - 1)
		if stops:
			var gaps := places.map(func(at: Vector3) -> float:
				var apart := at - stops[-1]
				return Vector2(apart.x, apart.z).length() + absf(apart.y) * CreatureTuning.OWNER_STROLL_CLIMB)
			next = gaps.find(gaps.min())
		stops.append(places.pop_at(next))
	return stops
