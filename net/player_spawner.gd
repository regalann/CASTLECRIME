class_name NetPlayerSpawner
extends Node3D
## Odadaki her oyuncu için bir gövde açar, ayrılanınkini siler. Bölüm sahnesine konur.
## Doğma noktası oyuncunun slot'una göre seçilir; oyuncu noktanın +Z yönüne bakar.

## Kökü PlayerBody olan sahne. Yetkisi ve NetBody'si burada verilir.
@export var player_scene: PackedScene
## Yalnızca bu makinedeki oyuncunun gövdesine eklenen kamera ve girdi (PlayerRig). Boş olabilir.
@export var local_rig: PackedScene
## Boş olabilir. Her makinede aynı sahne yolunda durmalıdır.
@export var voice: VoiceChat
## Boşsa çocuk Marker3D'ler kullanılır.
@export var spawn_points: Array[Marker3D] = []

var bodies: Dictionary[int, PlayerBody] = {}

func _ready() -> void:
	if spawn_points.is_empty():
		spawn_points.assign(find_children("*", "Marker3D", false, false))
	EventBus.player_joined.connect(_spawn)
	EventBus.player_left.connect(_despawn)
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
	var slot := Net.players[peer_id].slot
	var at := spawn_position(slot)
	body.position = to_local(at)
	if spawn_points:
		body.rotation.y = spawn_points[slot % spawn_points.size()].global_rotation.y + PI
	bodies[peer_id] = body
	add_child(body)
	if local_rig and peer_id == Net.my_id():
		var rig: PlayerRig = local_rig.instantiate()
		body.add_child(rig)
		net_body.camera = rig.camera
		rig.camera.make_current()
	if voice:
		voice.register_player(peer_id, body)
	if Net.is_host():
		Net.movement.teleport(peer_id, at)

func _despawn(peer_id: int) -> void:
	if bodies.has(peer_id):
		if voice:
			voice.unregister_player(peer_id)
		bodies[peer_id].queue_free()
		bodies.erase(peer_id)
