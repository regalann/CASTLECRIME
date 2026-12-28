extends Node3D
## Birlikte oynama denemesi: tek oda, 1-5 oyuncu, boy aktarımı, eşya ve sesli sohbet.
## Yalnızca geliştirme içindir; asıl lobi ekranı ui/ klasöründedir, buradaki metinler o yüzden koda yazılıdır.
##   godot --path . res://net/demo/net_demo.tscn -- --host
##   godot --path . res://net/demo/net_demo.tscn -- --join=192.168.1.20 --name=Ada

const REASONS: Dictionary[StringName, String] = {
	&"net_left": "Odadan çıktın.",
	&"net_full": "Oda dolu.",
	&"net_version_mismatch": "Oyun sürümleri farklı.",
	&"net_connect_failed": "Odaya bağlanılamadı. Adresi ve güvenlik duvarını kontrol et.",
	&"net_host_lost": "Oda sahibiyle bağlantı koptu.",
	&"net_kicked": "Odadan çıkarıldın.",
}

@onready var _level: Level = $Level
@onready var _spawner: NetPlayerSpawner = $Players
@onready var _menu: Control = $Ui/Menu
@onready var _name: LineEdit = $Ui/Menu/Box/Name
@onready var _address: LineEdit = $Ui/Menu/Box/Address
@onready var _message: Label = $Ui/Menu/Box/Message
@onready var _info: Label = $Ui/Info

func _ready() -> void:
	_spawner.spawn_points.assign(_level.markers(LevelMarker.Kind.PLAYER_SPAWN))
	for marker in _level.markers(LevelMarker.Kind.LOOT):
		_add_loot(marker)
	EventBus.session_started.connect(_on_session_started)
	EventBus.session_ended.connect(_on_session_ended)
	$Ui/Menu/Box/Host.pressed.connect(_host)
	$Ui/Menu/Box/Join.pressed.connect(_join)
	$Ui/Menu/Box/SteamHost.visible = Net.steam.is_ready()
	$Ui/Menu/Box/SteamHost.pressed.connect(_host_on_steam)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--name="):
			_name.text = arg.get_slice("=", 1)
		elif arg.begins_with("--join="):
			_address.text = arg.get_slice("=", 1)
			_join.call_deferred()
		elif arg == "--host":
			_host.call_deferred()

func _host() -> void:
	if Net.host(_name.text) != OK:
		_message.text = "Oda açılamadı. Bu bilgisayarda başka bir oda açık olabilir."

func _host_on_steam() -> void:
	if Net.steam.host() != OK:
		_message.text = "Steam odası açılamadı."

func _join() -> void:
	_message.text = "Bağlanılıyor..." if Net.join(_address.text, _name.text) == OK else "Adres geçersiz."

func _on_session_started() -> void:
	_menu.hide()
	_message.text = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_session_ended(reason: StringName) -> void:
	_menu.show()
	_message.text = REASONS.get(reason, reason)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _unhandled_input(event: InputEvent) -> void:
	if not Net.is_online():
		return
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Net.leave()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventKey and event.pressed and event.keycode == KEY_I:
		Net.steam.invite()
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(_delta: float) -> void:
	_info.visible = Net.is_online()
	if not _info.visible:
		return
	var lines: Array[String] = []
	for id: int in Net.players:
		lines.append("%s%s: %.2f m" % [Net.players[id].name, " (sen)" if id == Net.my_id() else "", Net.height_of(id)])
	if Net.steam.can_invite():
		lines.append("I: Steam'den arkadaş davet et")
	elif Net.is_host():
		lines.append("Arkadaşların bağlanacağı adres: %s" % ", ".join(_local_addresses()))
	lines.append("WASD yürü, Shift koş, Ctrl çömel, Boşluk zıpla\nArkadaşına bak, sağ tıkı basılı tut: boyunu ver\nEsc fareyi bırakır, ikinci Esc odadan çıkar")
	_info.text = "\n".join(lines)

func _local_addresses() -> Array:
	return Array(IP.get_local_addresses()).filter(func(a: String) -> bool:
		return a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."))

func _add_loot(marker: LevelMarker) -> void:
	const SIZE := 0.25
	var item := LootBody.new()
	item.name = "Loot%d" % marker.id
	item.position = marker.position + Vector3.UP * SIZE * 0.5
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3.ONE * SIZE
	item.add_child(shape)
	var view := MeshInstance3D.new()
	view.mesh = BoxMesh.new()
	view.mesh.size = Vector3.ONE * SIZE
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.95, 0.75, 0.2)
	view.material_override = gold
	item.add_child(view)
	var net_item := NetItemBody.new()
	net_item.item_id = marker.id
	item.add_child(net_item)
	add_child(item)
