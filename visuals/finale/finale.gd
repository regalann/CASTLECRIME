class_name Finale
extends CanvasLayer
## Günün son görüntüsü. Soygun bitince ekran kararır, yuvarlak perde açılır: kazanan ekip kamyonetle kaçar, son
## şatodan gün doğarken çıkar; kaybeden zindanda sıraya dizilir. Sahne şatodan ayrı, küçük bir dünyadır; o sürerken
## şato çizilmez. Seslerin dinlendiği kamera şatoda kalır.
##
## Arayüz için: sahne varken `visible` açıktır. Sonuç ekranı `seconds_left()` bitene kadar bekler, tuşa basılınca
## `skip()` çağırır; sonra sahnenin üstüne açılır.

const GROUP := &"finale"
const DARK := 0.18         # sn, perde açılmadan önceki karanlık
const OPENING := 0.45      # sn
const VAN_REACH := 7.0     # m, soygun biterken kamyonete bundan yakın olan ona yetişmiştir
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
}

var stage: FinaleStage

var _view := TextureRect.new()
var _iris := ColorRect.new()
var _port: SubViewport
var _jailed: Dictionary[int, bool] = {}

func _ready() -> void:
	layer = -1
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
	EventBus.session_ended.connect(func(_reason: StringName) -> void: close())
	EventBus.player_caught.connect(func(peer_id: int) -> void: _jailed[peer_id] = true)
	EventBus.player_freed.connect(func(peer_id: int) -> void: _jailed.erase(peer_id))
	get_viewport().size_changed.connect(_fit)

func _on_phase_changed(phase: EventBus.Phase, day: int) -> void:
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
	_jailed.clear()

## Sahneyi kurup perdeyi açar.
func open(new_stage: FinaleStage, layout: LevelLayout, theme: CastleTheme, crew: Array[FinaleStage.Actor]) -> void:
	close()
	stage = new_stage
	_port = SubViewport.new()
	_port.own_world_3d = true
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_port)
	_port.add_child(stage)
	stage.cue.connect(_on_cue)
	stage.setup(layout, theme, crew)
	stage.camera.make_current()
	_match_quality()
	_fit()
	_view.texture = _port.get_texture()
	_iris.show()
	show()

func close() -> void:
	if stage == null:
		return
	_view.texture = null
	_port.queue_free()
	_port = null
	stage = null
	hide()
	get_viewport().disable_3d = false

## Baştaki filmin bitmesine kalan süre; sahne yoksa 0.
func seconds_left() -> float:
	return maxf(stage.length() - stage.time, 0.0) if stage else 0.0

## Filmin sonuna atlar.
func skip() -> void:
	if stage:
		stage.skip()

func _process(_delta: float) -> void:
	if stage == null:
		return
	# Odanın dünyası bunu her karede yeniden yazar, o yüzden burada da her karede yazılır.
	get_viewport().disable_3d = true
	var paint: ShaderMaterial = _iris.material
	var opened := smoothstep(DARK, DARK + OPENING, stage.time)
	paint.set_shader_parameter(&"open", opened)
	paint.set_shader_parameter(&"shape", _iris.size)
	_iris.visible = opened < 1.0

## Sesler şatodaki kulağın önünden çıkar.
func _on_cue(what: StringName) -> void:
	var ear := get_viewport().get_camera_3d()
	EventBus.sound_requested.emit(SOUNDS[what], ear.global_position - ear.global_basis.z if ear else Vector3.ZERO)

func _fit() -> void:
	if _port:
		_port.size = Vector2i(get_window().size)

## Seçilen görüntü kalitesi burada da geçer.
func _match_quality() -> void:
	var main := get_viewport()
	_port.msaa_3d = main.msaa_3d
	_port.scaling_3d_scale = main.scaling_3d_scale
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	if atmosphere:
		CastleAtmosphere.tune(stage.air, atmosphere.quality)

## O günün planı; şato bu makinede duruyorsa ondan alınır.
func _layout(day: int) -> LevelLayout:
	var atmosphere: CastleAtmosphere = get_tree().get_first_node_in_group(CastleAtmosphere.GROUP)
	var castle := atmosphere.find_castle() if atmosphere else null
	if castle:
		return castle.layout
	castle = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
	var layout: LevelLayout = castle.layout_script.new()
	castle.free()
	return layout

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
		var slot: int = Net.players[body.peer_id].slot if body.peer_id in Net.players else out.size()
		gaps.append(body.global_position.distance_to(van.global_position) if van else 0.0)
		out.append(FinaleStage.Actor.make(slot, body.height, gaps[-1] > VAN_REACH or _jailed.has(body.peer_id)))
	# Kamyoneti biri sürmeli: hepsi geride kaldıysa en yakındaki yetişmiştir.
	if out and out.all(func(a: FinaleStage.Actor) -> bool: return a.late):
		out[gaps.find(gaps.min())].late = false
	out.sort_custom(func(a: FinaleStage.Actor, b: FinaleStage.Actor) -> bool: return a.slot < b.slot)
	return out
