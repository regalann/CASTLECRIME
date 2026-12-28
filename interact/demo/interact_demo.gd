extends Node3D
## Tek kişilik deneme: godot --path . res://interact/demo/interact_demo.tscn [-- --day=3]
## Tab ile üç hırsız arasında geçilir. K: kedi çarptı, Y: sahip yakaladı. Yazılar geliştirici içindir.

const Player := preload("res://player/player.tscn")
const Rig := preload("res://gameplay/player_rig.tscn")
const COLORS: Array[Color] = [Color("d9803f"), Color("4f8fc0"), Color("7aa35a")]
const WORDS: Dictionary[StringName, String] = {
	InteractOffer.TAKE: "Al", InteractOffer.HIDE: "Saklan", InteractOffer.LEAVE_HIDE: "Çık",
	InteractOffer.OPEN: "Aç", InteractOffer.CLOSE: "Kapat", InteractOffer.FREE: "Kurtar (basılı tut)",
	InteractOffer.LOAD: "Arabaya koy", InteractOffer.PULL: "Çek", InteractOffer.RELEASE: "Geri it",
	InteractOffer.HOLD: "Tut (basılı tut)", InteractOffer.COVER: "Ört", InteractOffer.UNCOVER: "Örtüyü al",
	InteractOffer.UNLOCK: "Kilidi aç", InteractOffer.PULL_FREE: "Arkadaşını çek (basılı tut)",
	InteractOffer.MEASURE: "Boyun tam, bekle",
	InteractOffer.TOO_HIGH: "Boyun yetmiyor, %.2f m gerek", InteractOffer.TOO_TALL: "Sığmıyorsun, en çok %.2f m",
	InteractOffer.JUMPING: "Yere bas", InteractOffer.POCKETS_FULL: "Ceplerin dolu",
	InteractOffer.HANDS_FULL: "Ellerin dolu", InteractOffer.OCCUPIED: "Dolu", InteractOffer.DOORWAY: "Önü kapalı",
	InteractOffer.LOCKED_IN: "Kilitli, bir arkadaşın açmalı", InteractOffer.NEEDS_CLOTH: "Bir örtü gerek",
	InteractOffer.NEEDS_DEEP_VOICE: "Kalın ses istiyor, en az %.2f m",
	InteractOffer.NEEDS_THIN_VOICE: "İnce ses istiyor, en çok %.2f m",
	InteractOffer.WRONG_HEIGHT: "Boyun tam %.2f m olmalı",
}

var level: Level
var bodies: Array[PlayerBody] = []
var rig: PlayerRig
var active := 0
var _hint := ""
var _total := 0
var _progress := 0.0
var _label := Label.new()
var _interaction := Interaction.new()

func _ready() -> void:
	var day := 1
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--day="):
			day = arg.get_slice("=", 1).to_int()
	level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	level.day = day
	add_child(level)
	add_child(HeightTransfer.new())
	_interaction.name = "Interaction"
	add_child(_interaction)
	_add_light()
	_add_labels()
	var spawns := level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	for i in 3:
		var body: PlayerBody = Player.instantiate()
		body.peer_id = i + 1
		body.position = spawns[i].global_position + Vector3.UP * 0.05
		body.rotation.y = spawns[i].global_rotation.y + PI
		add_child(body)
		var paint := StandardMaterial3D.new()
		paint.albedo_color = COLORS[i]
		_mesh(body).material_override = paint
		bodies.append(body)
	EventBus.interact_target_changed.connect(_on_target)
	EventBus.interact_progress_changed.connect(func(r: float) -> void: _progress = r)
	EventBus.item_secured.connect(func(_id: int, value: int) -> void: _total += value)
	control(0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await level.wait_navigation()
	EventBus.castle_ready.emit(day)
	EventBus.phase_changed.emit(EventBus.Phase.HEIST, day)

func control(index: int) -> void:
	if rig:
		rig.controls_enabled = false
		_mesh(bodies[active]).show()
		rig.free()
	active = index
	rig = Rig.instantiate()
	bodies[index].add_child(rig)
	_mesh(bodies[index]).hide()

func _mesh(body: Node) -> MeshInstance3D:
	return body.get_node(^"Placeholder")

func _on_target(action: StringName, subject: StringName, value: int, blocker: StringName, height: float) -> void:
	_hint = ""
	if action:
		_hint = "%s: %s%s" % [WORDS[action], subject, " (%d)" % value if value else ""]
	if blocker:
		_hint = "%s: %s" % [subject, WORDS[blocker] % height if height else WORDS[blocker]]

func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if event.is_action_pressed(Controls.PAUSE):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif key and key.pressed and not key.echo:
		match key.physical_keycode:
			KEY_TAB: control((active + 1) % bodies.size())
			KEY_K: EventBus.drop_forced.emit(bodies[active].peer_id)
			KEY_Y: EventBus.player_caught.emit(bodies[active].peer_id)

func _process(_delta: float) -> void:
	var me := bodies[active]
	var bag: Array[String] = []
	for slot in InteractTuning.POCKETS + 1:
		var item := _interaction.items.held(me.peer_id, slot)
		var text := "%s" % item.tag if item else "-"
		bag.append("[%s]" % text if slot == _interaction.items.active_slot(me.peer_id) else text)
	_label.text = "\n".join([
		"%d. hırsız, %.2f m   arabada: %d" % [me.peer_id, me.height, _total],
		"cepler: %s   eller: %s" % ["  ".join(bag.slice(0, InteractTuning.HANDS)), bag[InteractTuning.HANDS]],
		"E  " + _hint + ("  %d%%" % (_progress * 100.0) if _progress else "") if _hint else "",
		"E al, sol tık fırlat veya sütü koy, G bırak, 1-5 cep, sağ tık boy ver, Tab öbür hırsız",
	])

func _add_labels() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_label.position = Vector2(20, 16)
	_label.add_theme_font_size_override(&"font_size", 20)
	_label.add_theme_constant_override(&"outline_size", 6)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	layer.add_child(_label)
	var dot := ColorRect.new()
	dot.size = Vector2(4, 4)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
	layer.add_child(dot)

func _add_light() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color(0.10, 0.12, 0.22)
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color(0.85, 0.82, 0.9)
	world.environment.ambient_light_energy = 0.6
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-55, 35, 0)
	moon.light_energy = 0.6
	add_child(moon)
	for r in level.layout.rooms:
		if r.open_sky:
			continue
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(r.rect.get_center().x, 3.0, r.rect.get_center().y)
		lamp.omni_range = maxf(r.rect.size.x, r.rect.size.y)
		lamp.light_color = Color(1.0, 0.86, 0.66)
		lamp.light_energy = 1.6
		add_child(lamp)
