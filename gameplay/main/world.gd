class_name GameWorld
extends Node3D
## Bir oda açıkken yaşayan her şey: günün şatosu, kurallar, boy defteri, oyuncular.
## Alt düğümlerin adları her makinede aynıdır, değiştirme: RPC'ler onları yoluyla bulur.

const WARM_UP_FRAMES := 5

@onready var castles: CastleLoader = $Castles
@onready var players: NetPlayerSpawner = $Players
@onready var _curtain: ColorRect = $Curtain/Black

var _controls_enabled := true
var _phase := EventBus.Phase.LOBBY
var _placed := false   # kurulu şatoda ya da üste doğma yerine konduk
var _drawn := false    # kurulan yer perdenin arkasında birkaç kare çizildi
var _waiting := true   # yer hazır değil ya da yoldayız; perde kapalı, gövde durur
var _fade: Tween
var _seen_frames := 0  # perde açıldıktan sonra çizilen kare

## Sahneye eklenmeden önce çağrılır.
func setup(voice: VoiceChat, controls_enabled: bool, save_path: String) -> void:
	_controls_enabled = controls_enabled
	(get_node(^"Players") as NetPlayerSpawner).voice = voice
	(get_node(^"Director") as GameDirector).save_path = save_path

func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	castles.loaded.connect(_on_castle_loaded)
	Net.movement.teleported.connect(_on_teleported)
	players.body_added.connect(_on_body_added)
	for id: int in players.bodies:
		_on_body_added(id, players.bodies[id])

func _exit_tree() -> void:
	get_viewport().disable_3d = false

## Üs yoksa lobi ekranı şatoyu bütünüyle örter; arkada boşuna çizilmesin. İlk birkaç kare yine de çizilir ki
## ekran kartı hazırlığını orada yapsın, soygunun ilk anı takılmasın.
func _process(_delta: float) -> void:
	_seen_frames = 0 if _waiting else _seen_frames + 1
	get_viewport().disable_3d = _phase == EventBus.Phase.LOBBY and not has_hideout() and _seen_frames > WARM_UP_FRAMES

func rig() -> PlayerRig:
	var body := players.local_body()
	if body:
		for child in body.get_children():
			if child is PlayerRig:
				return child
	return null

func set_controls_enabled(on: bool) -> void:
	_controls_enabled = on
	_update_controls()

## Perde kapalıyken bakış da kilitlidir: yeni yere, doğma noktasının gösterdiği yöne bakarak varılır.
func _update_controls() -> void:
	if rig():
		rig().controls_enabled = _controls_enabled and not _waiting

func is_waiting() -> bool:
	return _waiting

## Soygunlar arasında gezilen bir üs var mı? Yoksa lobi yalnızca bir ekrandır.
func has_hideout() -> bool:
	return not castles.hideout_scene.is_empty()

func _on_body_added(peer_id: int, body: PlayerBody) -> void:
	body.waiting = _waiting
	if peer_id == Net.my_id():
		_update_controls()

## Üs de şato da baştan kurulur. O sırada gövde boşluğa düşmesin, ekran da kurulumu göstermesin.
## Yolda şatosu önce kurulan ötekileri bekler: soygun herkese aynı anda açılır.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	_phase = phase
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		_placed = false
		_drawn = false
		_set_waiting(true)
	_open_if_ready()
	if phase == EventBus.Phase.HEIST and Net.is_host() and not has_hideout():
		# Lobide gezenler soyguna eşit başlasın.
		players.respawn_all()

## Şato hazırken host bizi doğma yerine koydu.
func _on_teleported(peer_id: int, _position: Vector3) -> void:
	if peer_id == Net.my_id() and castles.is_loaded(castles.day):
		_placed = true
		_open_if_ready()

func _on_castle_loaded(_day: int) -> void:
	_drawn = true
	_open_if_ready()

func _open_if_ready() -> void:
	if _placed and _drawn and _phase != EventBus.Phase.TRAVEL:
		_set_waiting(false)

func _set_waiting(on: bool) -> void:
	if _waiting == on:
		return
	_waiting = on
	for body: PlayerBody in players.bodies.values():
		body.waiting = on
	_update_controls()
	if on and rig():
		rig().look_ahead()
	if _fade:
		_fade.kill()
	_curtain.show()
	_curtain.modulate.a = 1.0
	if not on:
		_fade = create_tween()
		_fade.tween_property(_curtain, ^"modulate:a", 0.0, Tuning.CURTAIN_FADE)
		_fade.tween_callback(_curtain.hide)
