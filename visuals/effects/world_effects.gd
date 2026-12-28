class_name WorldEffects
extends Node3D
## Oyundaki olayların görüntüsü. Yalnızca EventBus dinler; hiçbir şeye karar vermez.
## Oyun sahnesine bir tane konur, her makinede çalışır.

const BUMP := 1.2        # bu şiddetten gürültülü düşen eşya yıldız da çıkarır
const COIN_VALUE := 25   # arabaya konan eşyanın bu kadarlık değerine bir para
const COINS_MAX := 24
const HEAD_GAP := 0.25   # işaret başın bu kadar üstünde

## Boy hortumları: [veren, alan] -> hortum.
var hoses: Dictionary[Vector2i, HeightHose] = {}
var rings := NoiseRings.new()

var _signs: Dictionary[Node3D, MoodSign] = {}

func _ready() -> void:
	add_child(rings)
	add_child(LootGlints.new())
	EventBus.noise_made.connect(_on_noise)
	EventBus.height_flow_started.connect(_on_flow_started)
	EventBus.height_flow_stopped.connect(_on_flow_stopped)
	EventBus.item_picked_up.connect(_on_item_picked_up)
	EventBus.item_dropped.connect(_on_item_dropped)
	EventBus.item_secured.connect(_on_item_secured)
	EventBus.cat_state_changed.connect(_on_cat_state)
	EventBus.owner_state_changed.connect(_on_owner_state)
	EventBus.obstacle_state_changed.connect(_on_obstacle_state)
	EventBus.player_caught.connect(_on_player_caught)
	EventBus.player_freed.connect(_on_player_freed)
	EventBus.player_left.connect(_on_player_left)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _drop_hoses())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _drop_hoses())

func body(peer_id: int) -> Node3D:
	for node in get_tree().get_nodes_in_group(&"players"):
		if node.get(&"peer_id") == peer_id:
			return node
	return null

func _on_noise(at: Vector3, loudness: float, kind: EventBus.NoiseKind, _peer_id: int) -> void:
	match kind:
		EventBus.NoiseKind.STEP:
			rings.show_noise(at, loudness)
		EventBus.NoiseKind.ITEM:
			rings.show_noise(at, loudness)
			if loudness >= BUMP:
				Particles.burst(self, at, 7, 0.6, Particles.star_mesh(0.11), Color("ffe27a"), 2.6, 3.0)
			Particles.burst(self, at, 8, 0.7, Particles.puff_mesh(0.09), Color(0.86, 0.80, 0.72, 0.55), 1.1, 0.4)
		EventBus.NoiseKind.CAT, EventBus.NoiseKind.OBSTACLE:
			rings.show_noise(at, loudness)

func _on_flow_started(giver_id: int, receiver_id: int) -> void:
	_on_flow_stopped(giver_id, receiver_id, EventBus.HeightStop.RELEASED)
	var giver := body(giver_id)
	var receiver := body(receiver_id)
	if giver == null or receiver == null:
		return
	var hose := HeightHose.between(giver, receiver)
	hoses[Vector2i(giver_id, receiver_id)] = hose
	add_child(hose)

func _on_flow_stopped(giver_id: int, receiver_id: int, _reason: EventBus.HeightStop) -> void:
	var key := Vector2i(giver_id, receiver_id)
	if hoses.has(key):
		hoses[key].stop()
		hoses.erase(key)

func _on_item_picked_up(_item_id: int, peer_id: int) -> void:
	var who := body(peer_id)
	if who:
		Particles.burst(self, who.global_position + Vector3.UP * _height(who) * 0.6, 6, 0.5, Particles.star_mesh(0.07), Color("ffe27a"), 1.6, 1.0)

func _on_item_dropped(_item_id: int, at: Vector3) -> void:
	Particles.burst(self, at, 5, 0.5, Particles.puff_mesh(0.07), Color(0.86, 0.80, 0.72, 0.55), 0.8, 0.4)

## Arabaya konan eşyanın değeri para olarak fışkırır.
func _on_item_secured(_item_id: int, value: int) -> void:
	var area := get_tree().get_first_node_in_group(&"level_extraction") as Node3D
	if area == null:
		return
	var at := area.global_position
	for shape: CollisionShape3D in area.find_children("*", "CollisionShape3D", true, false):
		at = shape.global_position
	Particles.burst(self, at + Vector3.UP * 0.8, clampi(value / COIN_VALUE, 3, COINS_MAX), 1.3, Particles.coin_mesh(), Color("ffc928"), 5.5, 9.0)

func _on_cat_state(cat_id: int, state: EventBus.CatState) -> void:
	for cat in get_tree().get_nodes_in_group(&"cats"):
		if cat.get(&"cat_id") == cat_id:
			set_mood(cat, {
				EventBus.CatState.SLEEPING: MoodSign.Mood.SLEEP,
				EventBus.CatState.STIRRING: MoodSign.Mood.CURIOUS,
				EventBus.CatState.CHASING: MoodSign.Mood.ANGRY,
				EventBus.CatState.SCARED: MoodSign.Mood.SCARED,
				EventBus.CatState.DRINKING: MoodSign.Mood.HAPPY,
			}[state])

func _on_owner_state(state: EventBus.OwnerState) -> void:
	var castle_owner := get_tree().get_first_node_in_group(&"castle_owner") as Node3D
	if castle_owner:
		set_mood(castle_owner, {
			EventBus.OwnerState.SLEEPING: MoodSign.Mood.SLEEP,
			EventBus.OwnerState.SEARCHING: MoodSign.Mood.CURIOUS,
			EventBus.OwnerState.CHASING: MoodSign.Mood.ANGRY,
			EventBus.OwnerState.RETURNING: MoodSign.Mood.NONE,
		}[state], 0.5)

func _on_obstacle_state(obstacle_id: int, tag: StringName, state: int) -> void:
	if not ObstacleMoods.MOODS.has(tag):
		return
	for creature in get_tree().get_nodes_in_group(&"obstacles"):
		# Anahtarı çekilen asker kendi üye kimliğiyle bildirilir ve sürüsünden ayrılır.
		var alone: bool = creature.get(&"member_id") == obstacle_id
		if creature.get(&"tag") == tag and (alone or creature.get(&"obstacle_id") == obstacle_id and not creature.get(&"unwound")):
			set_mood(creature, ObstacleMoods.mood_of(tag, state), ObstacleMoods.size_of(tag))

## Canlının başının üstüne işaret koyar. Yüksekliği `sign_height` alanından, yoksa görünen boyundan alır.
func set_mood(who: Node3D, mood: MoodSign.Mood, size := 0.38) -> void:
	if not _signs.has(who):
		var mark := MoodSign.new()
		mark.size = size
		mark.position.y = (who.get(&"sign_height") if &"sign_height" in who else _visible_top(who)) + HEAD_GAP
		who.add_child(mark)
		_signs[who] = mark
		who.tree_exiting.connect(func() -> void: _signs.erase(who))
	_signs[who].mood = mood

func _on_player_caught(peer_id: int) -> void:
	var who := body(peer_id)
	if who:
		Particles.burst(self, who.global_position + Vector3.UP * _height(who), 10, 0.9, Particles.star_mesh(0.14), Color("ff5a4a"), 3.0, 3.0)

func _on_player_freed(peer_id: int) -> void:
	var who := body(peer_id)
	if who:
		Particles.burst(self, who.global_position + Vector3.UP * _height(who), 12, 0.9, Particles.star_mesh(0.11), Color("8affa0"), 3.0, 3.0)

func _on_player_left(peer_id: int) -> void:
	for key: Vector2i in hoses.keys():
		if peer_id in [key.x, key.y]:
			_on_flow_stopped(key.x, key.y, EventBus.HeightStop.UNAVAILABLE)

func _drop_hoses() -> void:
	for key: Vector2i in hoses.keys():
		_on_flow_stopped(key.x, key.y, EventBus.HeightStop.UNAVAILABLE)

func _height(who: Node3D) -> float:
	return who.get(&"body_height") if &"body_height" in who else Tuning.HEIGHT_BASE

func _visible_top(who: Node3D) -> float:
	var top := 0.4
	for mesh: MeshInstance3D in who.find_children("*", "MeshInstance3D", true, false):
		var box := who.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
		top = maxf(top, box.end.y)
	return top
