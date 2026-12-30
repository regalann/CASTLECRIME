extends TestCase
## Yerel oyuncunun eli: gerçek kamera, gerçek tuşlar.

var stage: HeistStage
var me: PlayerBody
var rig: PlayerRig

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	me = stage.player(1, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	rig = preload("res://gameplay/player_rig.tscn").instantiate()
	me.add_child(rig)
	await frames(5)

func after_each() -> void:
	for action: StringName in [Controls.INTERACT, Controls.USE_ITEM, Controls.DROP_ITEM, Controls.SLOT_2,
			Controls.SLOT_5, Controls.SLOT_NEXT, Controls.SLOT_PREVIOUS, Controls.EMOTE]:
		Input.action_release(action)

func _look_at(point: Vector3) -> void:
	var to := point - (me.global_position + Vector3.UP * me.eye_height())
	me.rotation.y = atan2(-to.x, -to.z)
	rig._pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await get_tree().process_frame
	await frames(3)

func _tap(action: StringName, held := 2) -> void:
	Input.action_press(action)
	await frames(held)
	Input.action_release(action)
	await frames(2)

func _hint() -> Array:
	return stage.seen(&"interact_target_changed").back()

func test_look_and_take() -> void:
	var i := stage.low_item()
	await stage.stand_by(me, i.grab_point())
	await _look_at(i.global_position + Vector3.UP * 0.1)
	equal("ipucu", _hint(), [InteractOffer.TAKE, ItemCatalog.subject(i.tag), i.value, &"", 0.0])
	await _look_at(me.global_position - (i.global_position - me.global_position) + Vector3.UP)
	check("arkasını dönünce ipucu gider", _hint()[1] != ItemCatalog.subject(i.tag))
	await _look_at(i.global_position + Vector3.UP * 0.1)
	await _tap(Controls.INTERACT)
	equal("E ile alındı", i.state, GameItem.State.HELD)
	check("eldeki eşya kameranın önünde", rig.camera.global_position.distance_to(i.global_position) < 1.5 and i.visible)
	await _tap(Controls.SLOT_2)
	equal("2. cep seçili", stage.interaction.items.active_slot(1), 1)
	await get_tree().process_frame
	check("cepteki görünmez", not i.visible)
	await _tap(Controls.DROP_ITEM)
	equal("boş cep bir şey bırakmaz", i.state, GameItem.State.HELD)
	for row: Array in [[Controls.SLOT_5, 4], [Controls.SLOT_NEXT, 0], [Controls.SLOT_PREVIOUS, 4], [Controls.SLOT_PREVIOUS, 3]]:
		await _tap(row[0])
		equal("%s ile gelinen cep" % row[0], stage.interaction.items.active_slot(1), row[1])

## Çark açıkken sol tık seçim yapar; elindeki ganimet uçup gitmez.
func test_click_in_the_emote_wheel_does_not_throw() -> void:
	stage.add_child(Emoting.new())
	var i := stage.low_item()
	stage.interaction.items.take(1, i)
	Input.action_press(Controls.EMOTE)
	await frames(18)
	await _tap(Controls.USE_ITEM)
	equal("çark açıkken tık fırlatmaz", i.state, GameItem.State.HELD)
	Input.action_release(Controls.EMOTE)
	await frames(3)
	await _tap(Controls.USE_ITEM)
	check("çark kapanınca fırlatır", i.state != GameItem.State.HELD)

## Kendini dışarıdan görürken eşya gözün önünde küçücük asılı kalmaz, gövdesinin yanında gerçek boyundadır.
func test_held_loot_goes_to_the_body_while_seen_from_outside() -> void:
	# Kese gibi ufak eşya elde de gerçek boyundadır; küçültülecek kadar büyüğü seçilir.
	var i := stage.find(func(item: GameItem) -> bool:
			return item.value > 0 and not item.large and item.size[item.size.max_axis_index()] > InteractTuning.VIEW_SIZE * 1.2)
	stage.interaction.items.take(1, i)
	await frames(5)
	await process_frames(2)
	var small := i._model.scale.x
	check("gözün önünde küçültülür", small < 1.0)
	EventBus.player_emoted.emit(1, &"twerk")
	await frames(ceili(OutsideCamera.MOVE_TIME * 60.0) + 5)
	await process_frames(2)
	near("dışarıdan gerçek boyunda", i._model.scale.x, 1.0, 0.001)
	var gap := i.global_position - me.global_position
	near("belinin hizasında", gap.y, me.body_height * 0.5, 0.1)
	check("elinin uzağında değil: %.2f m" % Vector2(gap.x, gap.z).length(), Vector2(gap.x, gap.z).length() < 0.8)
	EventBus.player_emoted.emit(1, &"")
	await frames(ceili(OutsideCamera.MOVE_TIME * 60.0) + 5)
	await process_frames(2)
	near("bitince yine gözünün önünde", i._model.scale.x, small, 0.001)

func test_too_high_tells_needed_height() -> void:
	var i := stage.high_item()
	await stage.stand_by(me, i.grab_point())
	await _look_at(i.global_position + Vector3.UP * i.size.y * 0.5)
	equal("engel", _hint()[3], InteractOffer.TOO_HIGH)
	near("gereken boy", _hint()[4], i.grab_point().y - InteractRules.floor_under(me) - Tuning.REACH_ABOVE_HEAD, 0.02)
	await _tap(Controls.INTERACT)
	equal("alınmadı", i.state, GameItem.State.RESTING)

func test_menu_blocks_hands() -> void:
	var i := stage.low_item()
	await stage.stand_by(me, i.grab_point())
	await _look_at(i.global_position + Vector3.UP * 0.1)
	rig.controls_enabled = false
	await _tap(Controls.INTERACT)
	equal("menü açıkken alınmaz", i.state, GameItem.State.RESTING)
	equal("ipucu gizli", _hint()[0], &"")

func test_hold_to_free_friend() -> void:
	var friend := stage.player(2, me.global_position + Vector3(1, 0, 0))
	await frames(2)
	EventBus.player_caught.emit(2)
	await frames(3)
	var door := stage.interaction.jail.door
	var out := door.global_position - friend.global_position
	me.teleport(door.global_position + door.global_basis.z * signf(door.global_basis.z.dot(out)) * 1.0 + Vector3.UP * 0.05)
	await _look_at(door.global_position + Vector3.UP * 1.2)
	equal("kurtarma ipucu", _hint()[0], InteractOffer.FREE)
	await _tap(Controls.INTERACT, 20)
	equal("erken bırakınca açılmaz", door.state, Door.CLOSED)
	await _tap(Controls.INTERACT, int(InteractTuning.FREE_TIME * 60) + 10)
	equal("basılı tutunca açılır", door.state, Door.OPEN)
	equal("arkadaş kurtuldu", stage.seen(&"player_freed"), [[2]])

func test_hide_with_keys_and_look_around() -> void:
	var s := stage.spot(&"wardrobe")
	await stage.stand_by(me, s.global_transform * Vector3(0, 0.5, 0.55), 0.4, 1.0)
	await _look_at(s.global_position + Vector3.UP * 1.2)
	equal("saklanma ipucu", [_hint()[0], _hint()[3]], [InteractOffer.HIDE, &""])
	await _tap(Controls.INTERACT)
	check("saklandı", stage.interaction.hiding.is_hidden(1))
	equal("çıkma ipucu", _hint()[0], InteractOffer.LEAVE_HIDE)
	await get_tree().process_frame
	check("göz içeride", rig.camera.global_position.distance_to(s.global_position) < 2.3)
	await _tap(Controls.INTERACT)
	check("çıktı", not stage.interaction.hiding.is_hidden(1))

## Host çıkınca bağlantı, oturumdan bir an önce kapanır; o arada şato kurulur ya da E'ye basılırsa hata çıkmaz.
func test_asks_nothing_once_the_host_is_gone() -> void:
	var peer := ENetMultiplayerPeer.new()
	peer.create_client("127.0.0.1", 40000)
	multiplayer.multiplayer_peer = peer
	Net.state = Net.State.ONLINE
	peer.close()
	check("istemcidir", not stage.interaction.is_host())
	stage.interaction._on_castle_ready(1)
	stage.interaction.request_interact(1, &"van:0")
	stage.interaction.request_release(1, &"van:0")
	stage.interaction.request_use(1, Vector3.FORWARD)
	stage.interaction.request_drop(1)
	stage.interaction.request_select(1, 1)
	Net.state = Net.State.OFFLINE
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
