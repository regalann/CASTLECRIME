class_name GameMain
extends Node3D
## Oyunun açılış sahnesi. Menü ile oyun arasındaki geçişi yönetir, oyun kurallarına karışmaz.
## Odaya girilince GameWorld sahneye eklenir, çıkılınca silinir; menüdeyken şato yüklenmez, mikrofon kapalıdır.
##
## Yalnızca denemeler için, Steam'siz ve menüyü atlayarak bağlanan komutlar (oyuncular arkadaşlarıyla Steam'den oynar):
##   godot --path . -- --host --name=Ada
##   godot --path . -- --join=127.0.0.1 --name=Bora        (isteğe bağlı: --port=24565)

const World := preload("res://gameplay/main/world.tscn")

@onready var voice: VoiceChat = $Voice
@onready var ui: UiRoot = $Ui
@onready var exit: GameExit = $Exit
@onready var _menu_camera: Camera3D = $MenuCamera

## Odada değilken null. Yolu her makinede aynı olmalı: RPC'ler düğümü yoluyla bulur.
var world: GameWorld
## Testler oyuncunun kaydına dokunmasın diye değiştirir.
var save_path := SaveStore.DEFAULT_PATH:
	set(value):
		save_path = value
		if is_node_ready():
			ui.save = SaveStore.new(value)

func _ready() -> void:
	Controls.ensure_actions()
	ui.voice = voice
	ui.save = SaveStore.new(save_path)
	ui.menu_open_changed.connect(_on_menu_open_changed)
	ui.quit_requested.connect(exit.quit)
	EventBus.session_started.connect(_on_session_started)
	EventBus.session_ended.connect(_on_session_ended)
	_read_command_line.call_deferred()

func _process(_delta: float) -> void:
	voice.push_to_talk(Net.is_online() and Input.is_action_pressed(Controls.PUSH_TO_TALK))

## Beklemeden kurulur: istemcide şato yükleyici, host'un ilk evre haberinden önce sahnede olmalı.
func _on_session_started() -> void:
	world = World.instantiate()
	world.name = "World"
	world.setup(voice, not ui.menu_open, save_path)
	add_child(world)
	ui.hideout = world.has_hideout()
	voice.mic_enabled = true

func _on_session_ended(_reason: StringName) -> void:
	voice.mic_enabled = false
	_menu_camera.make_current()
	if world:
		# Hemen çıkar: bir kare daha işlerse istemci bağlantısız kalınca kendini host sanıp kaydı açar.
		remove_child(world)
		world.queue_free()
		world = null

func _on_menu_open_changed(open: bool) -> void:
	if world:
		world.set_controls_enabled(not open)

func _read_command_line() -> void:
	if get_tree().current_scene != self:
		return
	var options: Dictionary[String, String] = {}
	for arg in OS.get_cmdline_user_args():
		options[arg.get_slice("=", 0)] = arg.get_slice("=", 1) if "=" in arg else ""
	if options.has("--host") or options.has("--join"):
		Net.transport = EnetTransport.new(options.get("--port", str(NetConfig.DEFAULT_PORT)).to_int())
	if options.has("--host"):
		Net.host(options.get("--name", ""))
	elif options.has("--join"):
		Net.join(options["--join"], options.get("--name", ""))
