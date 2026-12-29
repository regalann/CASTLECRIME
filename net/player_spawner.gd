class_name NetPlayerSpawner
extends Node3D
## Odadaki her oyuncu için bir gövde açar, ayrılanınkini siler. Oyun sahnesine bir tane konur.
## Doğma noktası oyuncunun slot'una göre seçilir; oyuncu noktanın +Z yönüne bakar.
## Şato ya da üs kurulunca (EventBus.castle_ready) herkesi oranın doğma noktalarına koyar.

signal body_added(peer_id: int, body: PlayerBody)
signal body_removed(peer_id: int)

const NO_CASTLE := -1

## Kökü PlayerBody olan sahne. Yetkisi ve NetBody'si burada verilir.
@export var player_scene: PackedScene
## Yalnızca bu makinedeki oyuncunun gövdesine eklenen kamera ve girdi (PlayerRig). Boş olabilir.
@export var local_rig: PackedScene
## Boş olabilir. Her makinede aynı sahne yolunda durmalıdır.
@export var voice: VoiceChat
## Boşsa çocuk Marker3D'ler kullanılır; şato kurulunca onun noktaları geçer.
@export var spawn_points: Array[Marker3D] = []

var bodies: Dictionary[int, PlayerBody] = {}

var _castle_day := NO_CASTLE              # bu makinede kurulu şatonun günü, üsteyse Castles.HIDEOUT
var _placed: Dictionary[int, bool] = {}   # host: bu şatoda kendi isteğiyle yerine konanlar
var _captive: Dictionary[int, bool] = {}  # host: zindandakiler

func _ready() -> void:
	if spawn_points.is_empty():
		spawn_points.assign(find_children("*", "Marker3D", false, false))
	EventBus.player_joined.connect(_spawn)
	EventBus.player_left.connect(_despawn)
	EventBus.session_started.connect(_request_placing)
	Net.movement.placing_requested.connect(_on_placing_requested)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.castle_ready.connect(use_castle)
	EventBus.player_caught.connect(func(id: int) -> void: _captive[id] = true)
	EventBus.player_freed.connect(func(id: int) -> void: _captive.erase(id))
	for id: int in Net.players:
		_spawn(id)

func spawn_position(slot: int) -> Vector3:
	if spawn_points.is_empty():
		return global_position
	# Nokta yetmezse fazlası aynı noktanın önüne dizilir.
	var row := slot / spawn_points.size()
	var point := spawn_points[slot % spawn_points.size()]
	return point.global_position + point.global_basis.z * row

## Yalnızca host: herkesi doğma noktasına döndürür (gün başı).
func respawn_all() -> void:
	for id: int in bodies:
		Net.movement.teleport(id, spawn_position(Net.players[id].slot))

## Eski yer yıkıldı, yenisi kuruluyor: üsse geç yerleşenin isteği yolda gelirse silinmiş noktalara bakılmasın.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL]:
		_castle_day = NO_CASTLE

## Bu makinede şato kuruldu.
func use_castle(day: int) -> void:
	_castle_day = day
	_placed.clear()
	_captive.clear()
	spawn_points.assign(get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.PLAYER_SPAWN]))
	spawn_points.sort_custom(func(a: LevelMarker, b: LevelMarker) -> bool: return a.id < b.id)
	var body := local_body()
	if body:
		_face_spawn(body)
	if Net.is_online() and Net.is_host():
		respawn_all()
	else:
		_request_placing()

## Şatosunu host'tan geç kuran ya da sonradan katılan istemci, hazır olunca yerine konmak ister.
func _request_placing() -> void:
	if _castle_day != NO_CASTLE:
		Net.movement.request_placing(_castle_day)

## Şato başına bir kez: istek, zindandan kaçış yolu olmasın. Çıkıp giren tutsak, şatosu kurulmadan hücresine
## konmuştur; o yine hücresine konur. Haber yine de gider, istemcinin perdesi bununla açılır.
func _on_placing_requested(peer_id: int, day: int) -> void:
	if day == _castle_day and not _placed.has(peer_id):
		_placed[peer_id] = true
		Net.movement.teleport(peer_id, Net.movement.position_of(peer_id) if _captive.has(peer_id)
				else spawn_position(Net.players[peer_id].slot))

func _face_spawn(body: PlayerBody) -> void:
	if spawn_points:
		var slot := Net.players[body.peer_id].slot
		body.global_rotation.y = spawn_points[slot % spawn_points.size()].global_rotation.y + PI

func local_body() -> PlayerBody:
	return bodies.get(Net.my_id())

func _spawn(peer_id: int) -> void:
	if bodies.has(peer_id):
		return
	var body: PlayerBody = player_scene.instantiate()
	body.name = str(peer_id)
	body.peer_id = peer_id
	body.set_multiplayer_authority(peer_id)
	var net_body := NetBody.new()
	net_body.name = "NetBody"
	body.add_child(net_body)
	var at := spawn_position(Net.players[peer_id].slot)
	body.position = to_local(at)
	bodies[peer_id] = body
	add_child(body)
	_face_spawn(body)
	if local_rig and peer_id == Net.my_id():
		var rig: PlayerRig = local_rig.instantiate()
		body.add_child(rig)
		net_body.camera = rig.camera
		rig.camera.make_current()
	if voice:
		voice.register_player(peer_id, body)
	if Net.is_host():
		Net.movement.teleport(peer_id, at)
	body_added.emit(peer_id, body)

func _despawn(peer_id: int) -> void:
	if bodies.has(peer_id):
		if voice:
			voice.unregister_player(peer_id)
		bodies[peer_id].queue_free()
		bodies.erase(peer_id)
		_placed.erase(peer_id)
		_captive.erase(peer_id)
		body_removed.emit(peer_id)
