class_name EventSounds
extends Node
## Oyundaki olayların sesi: eşya, boy aktarımı, mırıldanma, saklanma, yakalanma, süre.

const CHEST := Vector3(0, 1.0, 0)     # normal boyda; boyla birlikte yükselir
const ITEM_FIND := 1.5                # m, çarpma sesinin hangi eşyadan geldiğini ararken
const LAST_SECONDS := 30              # sn kala saat işlemeye başlar
const BELL_AT: Array[int] = [120, 60, 0]
const HEART_NEAR := 4.0               # m, sahip bu kadar yakınken kalp en hızlı
const HEART_FAR := 22.0
## Soygun sonu sahnelerinin sesleri; sahne kapanınca susar. Varışınkiler soygunla birlikte başlar, burada durmaz.
const ENDINGS: Array[StringName] = [&"finale/drive", &"finale/crash", &"finale/pillow", &"finale/crowd", &"finale/firework"]
## Eşya etiketinde geçen kelime -> malzeme. Sıra önemlidir, ilk uyan alınır.
const MATERIALS: Dictionary[String, StringName] = {
	"chest": &"metal_big", "armor": &"metal_big", "shield": &"metal_big", "statue": &"metal_big", "grandfather": &"wood",
	"coin": &"coins", "vase": &"glass", "porcelain": &"glass", "mirror": &"glass", "gem": &"glass", "egg": &"glass", "glass": &"glass",
	"bust": &"stone", "marble": &"stone", "figurine": &"stone",
	"painting": &"wood", "portrait": &"wood", "landscape": &"wood", "clock": &"wood", "globe": &"wood", "gramophone": &"wood",
	"box": &"wood", "wine": &"glass", "book": &"soft", "edition": &"soft", "cheese": &"soft", "bread": &"soft", "cloth": &"soft",
	"milk": &"glass", "bottle": &"glass", "corn": &"soft", "fish": &"soft", "biscuit": &"soft",
	"necklace": &"coins", "ring": &"coins", "jewelry": &"coins",
}

var _flows: Dictionary[Vector2i, Array] = {}       # (veren, alan) -> [verenin sesi, alanın sesi]
var _hums: Dictionary[int, SoundLoop] = {}
var _heart: SoundLoop
var _in_heist := false

@onready var _sfx: Sfx = %Sfx
@onready var _creatures: CreatureSounds = %Creatures

func _ready() -> void:
	EventBus.noise_made.connect(_on_noise_made)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.item_secured.connect(func(_id: int, _value: int) -> void: _sfx.play_flat(&"item/secure"))
	EventBus.height_flow_started.connect(_on_flow_started)
	EventBus.height_flow_stopped.connect(_on_flow_stopped)
	EventBus.humming_changed.connect(_on_humming_changed)
	EventBus.hide_entered.connect(_on_hide_entered)
	EventBus.hide_exited.connect(_on_hide_exited)
	EventBus.player_caught.connect(_on_player_caught)
	EventBus.player_freed.connect(func(id: int) -> void: _play_at_player(&"jail/keys", id))
	EventBus.heist_time_changed.connect(_on_heist_time_changed)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.session_ended.connect(func(_reason: StringName) -> void:
		_stop_loops()
		_sfx.hush(ENDINGS))
	EventBus.toast_requested.connect(func(_key: StringName) -> void: _sfx.play_flat(&"ui/toast"))

func _process(_delta: float) -> void:
	for flow: Array in _flows.values():
		for loop: Variant in flow:
			_tune_to_height(loop)
	for loop: Variant in _hums.values():
		_tune_to_height(loop)
	if is_instance_valid(_heart):
		_beat()

func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	_in_heist = phase == EventBus.Phase.HEIST
	if not _in_heist:
		_stop_loops()
	if phase in [EventBus.Phase.LOBBY, EventBus.Phase.HEIST]:
		_sfx.hush(ENDINGS)

func _stop_loops() -> void:
	for flow: Array in _flows.values():
		for loop: Variant in flow:
			_finish(loop)
	for loop: Variant in _hums.values() + [_heart]:
		_finish(loop)
	_flows.clear()
	_hums.clear()
	_heart = null

func _finish(loop: Variant) -> void:
	if is_instance_valid(loop):
		loop.finish()

func _play_at_player(cue: StringName, peer_id: int) -> void:
	var body := GameAudio.find_player(get_tree(), peer_id)
	if body:
		_sfx.play(cue, body.global_position + CHEST)

# --- Eşya ---

static func material_of(tag: StringName) -> StringName:
	for word in MATERIALS:
		if word in tag:
			return MATERIALS[word]
	return &"metal"

func _on_noise_made(at: Vector3, loudness: float, kind: EventBus.NoiseKind, _peer_id: int) -> void:
	if kind != EventBus.NoiseKind.ITEM:
		return
	var nearest: Node3D = null
	for item: Node3D in get_tree().get_nodes_in_group(&"loot_items"):
		var gap := item.global_position.distance_to(at)
		if gap < ITEM_FIND and (nearest == null or gap < nearest.global_position.distance_to(at)):
			nearest = item
	var tag: StringName = nearest.get(&"tag") if nearest and nearest.get(&"tag") else &""
	_sfx.play("item/hit_%s" % (material_of(tag) if tag else &"wood"), at, AudioRules.impact_db(loudness))

func _on_item_picked_up(item_id: int, peer_id: int) -> void:
	var material := &"soft"
	for item in get_tree().get_nodes_in_group(&"loot_items"):
		if item.get(&"item_id") == item_id:
			material = material_of(item.tag)
			if item.tag == &"safe_key":
				_play_at_player(&"jail/keys", peer_id)
	# Büyük metal ve taş için ayrı alma sesi yok.
	material = { &"metal_big": &"metal", &"stone": &"wood" }.get(material, material)
	_play_at_player("item/pick_%s" % material, peer_id)

# --- Boy aktarımı ve mırıldanma ---

func _on_flow_started(giver_id: int, receiver_id: int) -> void:
	var key := Vector2i(giver_id, receiver_id)
	var giver := GameAudio.find_player(get_tree(), giver_id)
	var receiver := GameAudio.find_player(get_tree(), receiver_id)
	if _flows.has(key) or giver == null or receiver == null:
		return
	_flows[key] = [_sfx.loop(&"height/shrink", giver, CHEST), _sfx.loop(&"height/grow", receiver, CHEST)]

func _on_flow_stopped(giver_id: int, receiver_id: int, reason: EventBus.HeightStop) -> void:
	var key := Vector2i(giver_id, receiver_id)
	if not _flows.has(key):
		return
	for loop: Variant in _flows[key]:
		_finish(loop)
	_flows.erase(key)
	match reason:
		EventBus.HeightStop.GIVER_AT_MIN:
			_play_at_player(&"height/limit", giver_id)
		EventBus.HeightStop.RECEIVER_AT_MAX:
			_play_at_player(&"height/limit", receiver_id)
		_:
			_play_at_player(&"height/stop", receiver_id)

func _on_humming_changed(peer_id: int, humming: bool) -> void:
	_finish(_hums.get(peer_id))
	_hums.erase(peer_id)
	var body := GameAudio.find_player(get_tree(), peer_id)
	if humming and body:
		_hums[peer_id] = _sfx.loop(&"voice/hum", body, CHEST)

## Uzunun sesi kalın, kısanınki ince: konuşmayla aynı oran. Ses, uzayan gövdenin göğsünde kalır.
func _tune_to_height(loop: Variant) -> void:
	if is_instance_valid(loop) and is_instance_valid(loop.target):
		loop.pitch_scale = HeightRules.voice_pitch(loop.target.height)
		loop.offset = CHEST * loop.target.height / Tuning.HEIGHT_BASE

# --- Saklanma ve yakalanma ---

func _on_hide_entered(spot_id: int, peer_id: int) -> void:
	_play_hide(spot_id, 1.0)
	if peer_id == Net.my_id() and not is_instance_valid(_heart):
		_heart = _sfx.loop(&"hide/heartbeat", null)
		_heart.level = 0.0

func _on_hide_exited(spot_id: int, peer_id: int) -> void:
	_play_hide(spot_id, 1.12)
	if peer_id == Net.my_id():
		_finish(_heart)
		_heart = null

func _play_hide(spot_id: int, pitch: float) -> void:
	for spot: Node3D in get_tree().get_nodes_in_group(&"level_hide"):
		if spot.get(&"id") == spot_id:
			_sfx.play("hide/%s" % spot.tag, spot.global_position + CHEST * 0.5, 0.0, pitch)

## Saklanan oyuncunun kalbi, sahip yaklaştıkça hızlanır ve yükselir; o uyurken susar.
func _beat() -> void:
	var danger := 0.0
	var castle_owner := _creatures.owner_node()
	if castle_owner and _creatures.owner_state != EventBus.OwnerState.SLEEPING:
		danger = 1.0 - clampf(inverse_lerp(HEART_NEAR, HEART_FAR, _sfx.distance_to_ear(castle_owner.global_position)), 0.0, 1.0)
	_heart.level = danger
	_heart.pitch_scale = lerpf(0.85, 1.4, danger)

func _on_player_caught(peer_id: int) -> void:
	if peer_id == Net.my_id():
		_sfx.play_flat(&"jail/caught")
	else:
		_play_at_player(&"jail/caught", peer_id)

# --- Süre ---

func _on_heist_time_changed(seconds_left: int) -> void:
	if not _in_heist:
		return
	if seconds_left in BELL_AT:
		_sfx.play_flat(&"time/bell")
	elif seconds_left < LAST_SECONDS:
		_sfx.play_flat(&"time/tick", lerpf(4.0, -6.0, float(seconds_left) / LAST_SECONDS))
