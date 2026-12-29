class_name Finale
extends CanvasLayer
## Gecenin başındaki ve sonundaki filmler. Üsten çıkan ekip, şato kurulana kadar gece yolundadır (`NightDrive`);
## bir şatoya ilk gelişte kamyonetle yanaşır. Soygun bitince ekran kararır, yuvarlak perde açılır: kazanan ekip
## kamyonetle kaçar, son şatodan gün doğarken çıkar; kaybeden zindanda sıraya dizilir. Sahne şatodan ayrı, küçük bir
## dünyadır; o sürerken oyuncunun gözünden bir şey çizilmez. Seslerin dinlendiği kamera şatoda kalır.
##
## Arayüz için: sahne varken `visible` açıktır. Sonuç ekranı `seconds_left()` bitene kadar bekler, tuşa basılınca
## `skip()` çağırır; sonra sahnenin üstüne açılır. Varışta sonuç ekranı yoktur: tuşu burası dinler, film bitince
## kendisi kapanır.

const GROUP := &"finale"
const FRESH := 3.0         # sn, soygun bundan önce başladıysa varış gösterilmez: yarıda katılan işine baksın
const GRACE := 0.4         # sn, soygunu başlatan tuş varışı geçmesin
const VAN_REACH := 7.0     # m, soygun biterken kamyonete bundan yakın olan ona yetişmiştir
const UNDER := -1          # katman; oyunun perdesi varışın üstünde aralanır
const OVER := 1            # yolda o perde kapalıdır, sahne onun önündedir; yazı daha da üsttedir
const LAST := 1000         # öteki düğümler o karedeki işini bitirsin
## Sahnenin anlarının sesi.
const SOUNDS: Dictionary[StringName, StringName] = {
	&"drive": &"finale/drive",
	&"crash": &"finale/crash",
	&"crowd": &"finale/crowd",
	&"throw": &"item/pick_soft",
	&"hit": &"finale/pillow",
	&"trip": &"item/hit_soft",
	&"firework": &"finale/firework",
	&"laugh": &"owner/laugh",
	&"arrive": &"finale/arrive",
	&"shush": &"finale/shush",
	&"peek": &"finale/peek",
	&"snore": &"finale/snore",
	&"thunder": FarLightning.THUNDER,
}
const ARRIVAL_SOUNDS: Array[StringName] = [&"finale/arrive", &"finale/shush", &"finale/peek", &"finale/snore"]

var stage: FinaleStage

var _view := TextureRect.new()
var _iris := ColorRect.new()
var _port: SubViewport
var _jailed: Dictionary[int, bool] = {}
var _visited: Dictionary[int, bool] = {}   # varışı gösterilmiş günler
var _phase := EventBus.Phase.LOBBY
var _warming := 0          # kare; şato yoldaki sahnenin arkasında çizilir
var _arriving := 0         # soygunu yeni başlayan gün; saati duyulana kadar bekler, o da aynı karede gelir

func _ready() -> void:
	process_priority = LAST
	add_to_group(GROUP)
	for part: Control in [_view, _iris]:
		part.set_anchors_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_iris.material = ShaderMaterial.new()
	(_iris.material as ShaderMaterial).shader = preload("iris.gdshader")
	hide()
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.session_ended.connect(_on_session_ended)
	EventBus.heist_time_changed.connect(_on_heist_time)
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void: if state != EventBus.OwnerState.SLEEPING: _wake_up())
	EventBus.cat_state_changed.connect(func(_cat: int, state: EventBus.CatState) -> void: if state == EventBus.CatState.CHASING: _wake_up())
	EventBus.player_stunned.connect(func(peer_id: int, _by: int, _seconds: float) -> void: _wake_up(peer_id))
	EventBus.player_shoved.connect(func(peer_id: int, _by: int, _velocity: Vector3) -> void: _wake_up(peer_id))
	EventBus.player_grabbed.connect(func(peer_id: int, _obstacle: int) -> void: _wake_up(peer_id))
	EventBus.player_caught.connect(_wake_up)
	EventBus.player_caught.connect(func(peer_id: int) -> void: _jailed[peer_id] = true)
	EventBus.player_freed.connect(func(peer_id: int) -> void: _jailed.erase(peer_id))
	get_viewport().size_changed.connect(_fit)

func _on_session_ended(_reason: StringName) -> void:
	_phase = EventBus.Phase.LOBBY
	_visited.clear()
	_wake_up()
	close()

func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
	_phase = phase
	match phase:
		EventBus.Phase.RESULTS, EventBus.Phase.VICTORY:
			var ride := Getaway.new()
			ride.grand = phase == EventBus.Phase.VICTORY
			var van := _find_van()
			if van:
				ride.haul = van.haul
			open(ride, _layout(day), CastleThemes.for_day(day), _crew(van))
		EventBus.Phase.GAME_OVER:
			open(Dungeon.new(), _layout(day), CastleThemes.for_day(day), _crew(null))
		_:
			close()
			if phase == EventBus.Phase.TRAVEL:
				_set_off.call_deferred(day)   # boylar bu haberle sıfırlanır
	_arriving = day if phase == EventBus.Phase.HEIST else 0
	_jailed.clear()

func _set_off(day: int) -> void:
	if _phase == EventBus.Phase.TRAVEL:
		open(NightDrive.new(), null, CastleThemes.for_day(day), _crew(null))

## Ekran kartı şatoya hazırlığını yolda yapsın: `CastleLoader`ın beklediği kareler sahnenin arkasında çizilir.
func _on_castle_ready(_day: int) -> void:
	if stage is NightDrive:
		_warming = CastleLoader.WARM_UP_FRAMES + 1

## Bir şatoya ilk geliş. Kaybedip aynı şatoya dönen onu yeniden izlemez.
func _on_heist_time(seconds_left: int) -> void:
	var day := _arriving
	_arriving = 0
	if day == 0 or _visited.has(day) or seconds_left < DayRules.heist_time(day) - FRESH:
		return
	var castle := _find_castle()
	if castle:
		_visited[day] = true
		var arrival := Arrival.new()
		arrival.castle = castle
		arrival.lights = _atmosphere().lights
		open(arrival, castle.layout, CastleThemes.for_day(day), _crew(null))

## Şatoda iş ciddileşti ya da bu oyuncunun başına bir şey geldi: varış biter, oyuncu önünü görür.
func _wake_up(peer_id := Net.my_id()) -> void:
	if stage is Arrival and peer_id == Net.my_id():
		skip()

## Sahneyi kurup perdeyi açar.
func open(new_stage: FinaleStage, layout: LevelLayout, theme: CastleTheme, crew: Array[FinaleStage.Actor]) -> void:
	close()
	stage = new_stage
	layer = OVER if stage is NightDrive else UNDER
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	_port.add_child(stage)
	stage.cue.connect(_on_cue)
	stage.setup(layout, theme, crew)
	stage.camera.make_current()
	# Haber bir sayaçtan geldiyse yerler ve kemikler bu karede kendiliğinden ekran kartına gitmez: kamera sıfır
	# noktasında, gövdeler görünmez kalırdı.
	for skeleton: Skeleton3D in stage.find_children("*", "Skeleton3D", true, false):
		skeleton.notification(Skeleton3D.NOTIFICATION_UPDATE_SKELETON)
	stage.propagate_call(&"force_update_transform")
	match_quality()
	_fit()
	_iris.show()
	show()
	_draw_stage()

func close() -> void:
	if stage == null:
		return
	_view.texture = null
	_port.process_mode = Node.PROCESS_MODE_DISABLED   # şato bu karede silinebilir, içine bir daha bakmasın
	_port.queue_free()
	_port = null
	stage = null
	_warming = 0
	hide()
	get_viewport().disable_3d = false

## Baştaki filmin bitmesine kalan süre; sahne yoksa 0.
func seconds_left() -> float:
	return maxf(stage.length() - stage.time, 0.0) if stage else 0.0

## Filmin sonuna atlar.
func skip() -> void:
	if stage == null:
		return
	stage.skip()
	if stage is Arrival:   # kamyonetin sesi oyunun üstünde sürmesin
		get_tree().call_group(Sfx.GROUP, &"hush", ARRIVAL_SOUNDS)

func _process(_delta: float) -> void:
	if stage and stage.is_over():
		close()
	if stage:
		_draw_stage()
		_warming = maxi(_warming - 1, 0)

## Üç dünyadan yalnız görünen çizilir.
func _draw_stage() -> void:
	# Odanın dünyası bunu her karede yeniden yazar, o yüzden burada da her karede yazılır.
	get_viewport().disable_3d = stage.source != FinaleStage.Source.PLAYER and _warming == 0
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if stage.source == FinaleStage.Source.STAGE else SubViewport.UPDATE_DISABLED
	if stage.window:
		stage.window.render_target_update_mode = SubViewport.UPDATE_ALWAYS if stage.source == FinaleStage.Source.WINDOW else SubViewport.UPDATE_DISABLED
	_view.visible = stage.source != FinaleStage.Source.PLAYER
	_view.texture = (stage.window if stage.source == FinaleStage.Source.WINDOW else _port).get_texture()
	var paint: ShaderMaterial = _iris.material
	paint.set_shader_parameter(&"open", stage.opened())
	paint.set_shader_parameter(&"middle", stage.middle())
	paint.set_shader_parameter(&"shape", _iris.size)
	_iris.visible = stage.opened() < 1.0

## Tuş oyuna da gider: basılan yürüme tuşu boşa gitmez. Konuşma tuşu filmi geçmez.
func _unhandled_input(event: InputEvent) -> void:
	if not stage is Arrival or stage.time < GRACE or not event.is_pressed() or event.is_echo() or event.is_action(Controls.PUSH_TO_TALK):
		return
	if event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton:
		skip()

## Sesler şatodaki kulağın önünden çıkar.
func _on_cue(what: StringName) -> void:
	var ear := get_viewport().get_camera_3d()
	EventBus.sound_requested.emit(SOUNDS[what], ear.global_position - ear.global_basis.z if ear else Vector3.ZERO)

func _fit() -> void:
	if stage:
		for port in _ports():
			port.size = Vector2i(get_window().size)

func _ports() -> Array[SubViewport]:
	return [_port, stage.window] if stage.window else [_port]

## Görüntü kalitesi filmde de geçer; film sürerken değişirse şatonun havası burayı çağırır.
func match_quality() -> void:
	if stage == null:
		return
	var main := get_viewport()
	for port in _ports():
		port.msaa_3d = main.msaa_3d
		port.scaling_3d_scale = main.scaling_3d_scale
	if _atmosphere():
		CastleAtmosphere.tune(stage.air, _atmosphere().quality)

## O günün planı; şato bu makinede duruyorsa ondan alınır.
func _layout(day: int) -> LevelLayout:
	var castle := _find_castle()
	return castle.layout if castle else DistantCastle.plan_of(day)

func _atmosphere() -> CastleAtmosphere:
	return get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)

func _find_castle() -> Level:
	return _atmosphere().find_castle() if _atmosphere() else null

func _find_van() -> VanBody:
	for van: VanBody in get_tree().root.find_children("*", "VanBody", true, false):
		if van is not GetawayVan:
			return van
	return null

## Oyuncuların o anki boyu, kılığı ve kamyonete yetişip yetişmediği.
func _crew(van: VanBody) -> Array[FinaleStage.Actor]:
	var out: Array[FinaleStage.Actor] = []
	var gaps: Array[float] = []
	for body: PlayerBody in get_tree().get_nodes_in_group(&"players"):
		var thief: NetPlayer = Net.players.get(body.peer_id)
		var slot := thief.slot if thief else out.size()
		gaps.append(body.global_position.distance_to(van.global_position) if van else 0.0)
		out.append(FinaleStage.Actor.make(slot, thief.hat if thief else slot, body.height, gaps[-1] > VAN_REACH or _jailed.has(body.peer_id)))
	# Kamyoneti biri sürmeli: hepsi geride kaldıysa en yakındaki yetişmiştir.
	if out and out.all(func(a: FinaleStage.Actor) -> bool: return a.late):
		out[gaps.find(gaps.min())].late = false
	out.sort_custom(func(a: FinaleStage.Actor, b: FinaleStage.Actor) -> bool: return a.slot < b.slot)
	return out
