class_name GameWorld
extends Node3D
## Bir oda açıkken yaşayan her şey: günün şatosu, kurallar, boy defteri, oyuncular.
## Alt düğümlerin adları her makinede aynıdır, değiştirme: RPC'ler onları yoluyla bulur.

@onready var castles: CastleLoader = $Castles
@onready var players: NetPlayerSpawner = $Players
@onready var _curtain: ColorRect = $Curtain/Black

var _controls_enabled := true
var _lamps := Node3D.new()
var _waiting := true  # şato kurulmadı ya da doğma yerine konmadık; perde kapalı
var _fade: Tween

## Sahneye eklenmeden önce çağrılır.
func setup(voice: VoiceChat, controls_enabled: bool, save_path: String) -> void:
	_controls_enabled = controls_enabled
	(get_node(^"Players") as NetPlayerSpawner).voice = voice
	(get_node(^"Director") as GameDirector).save_path = save_path

func _ready() -> void:
	_lamps.name = "Lamps"
	add_child(_lamps)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.castle_ready.connect(_on_castle_ready)
	Net.movement.teleported.connect(_on_teleported)
	players.body_added.connect(_on_body_added)
	for id: int in players.bodies:
		_on_body_added(id, players.bodies[id])

func rig() -> PlayerRig:
	var body := players.local_body()
	if body:
		for child in body.get_children():
			if child is PlayerRig:
				return child
	return null

func set_controls_enabled(on: bool) -> void:
	_controls_enabled = on
	if rig():
		rig().controls_enabled = on

func is_waiting() -> bool:
	return _waiting

func _on_body_added(peer_id: int, body: PlayerBody) -> void:
	if peer_id == Net.my_id():
		set_controls_enabled(_controls_enabled)
		body.set_physics_process(not _waiting)

## Yeni günde şato baştan kurulur. O sırada gövde boşluğa düşmesin, ekran da kurulumu göstermesin.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase == EventBus.Phase.LOBBY:
		_set_waiting(true)
	elif phase == EventBus.Phase.HEIST and Net.is_host():
		# Lobide gezenler soyguna eşit başlasın.
		players.respawn_all()

func _on_castle_ready(_day: int) -> void:
	_light_rooms(castles.castle)

## Şato hazırken host bizi doğma yerine koydu; oyun başlayabilir.
func _on_teleported(peer_id: int, _position: Vector3) -> void:
	if peer_id == Net.my_id() and castles.is_loaded(castles.day):
		_set_waiting(false)

func _set_waiting(on: bool) -> void:
	if _waiting == on:
		return
	_waiting = on
	if players.local_body():
		players.local_body().set_physics_process(not on)
	if _fade:
		_fade.kill()
	_curtain.show()
	_curtain.modulate.a = 1.0
	if not on:
		_fade = create_tween()
		_fade.tween_property(_curtain, ^"modulate:a", 0.0, Tuning.CURTAIN_FADE)
		_fade.tween_callback(_curtain.hide)

## Görseller masasının ışığı gelene kadar oda başına bir mum ışığı.
func _light_rooms(level: Level) -> void:
	for old in _lamps.get_children():
		old.queue_free()
	for room in level.layout.rooms:
		if room.open_sky:
			continue
		var lamp := OmniLight3D.new()
		var center := room.rect.get_center()
		lamp.position = Vector3(center.x, minf(room.height - 0.8, 4.5), center.y)
		lamp.omni_range = maxf(room.rect.size.x, room.rect.size.y)
		lamp.light_color = Color(1.0, 0.86, 0.66)
		lamp.light_energy = 1.4
		_lamps.add_child(lamp)
