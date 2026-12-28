extends TestCase
## Saklanma yerleri, zindan ve kapılar.

var stage: HeistStage
var me: PlayerBody
var friend: PlayerBody

func before_each() -> void:
	stage = HeistStage.new()
	add_child(stage)
	await stage.open()
	var spawns := stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)
	me = stage.player(1, spawns[0].global_position)
	friend = stage.player(2, spawns[1].global_position)
	await frames(5)

func _front(s: HideSpot) -> Vector3:
	return s.global_transform * Vector3(0, 0.5, (s.style().depth as float) + 0.1)

func _go(body: PlayerBody, s: HideSpot) -> bool:
	return await stage.stand_by(body, _front(s), 0.4, 1.0)

func _hide(body: PlayerBody, s: HideSpot) -> void:
	stage.interaction.request_interact(body.peer_id, s.key)
	await frames(2)

func test_every_spot_can_be_entered() -> void:
	for m in stage.level.markers(LevelMarker.Kind.HIDE):
		var s := stage.interaction.hiding.spot(m.id)
		stage.set_height(me, minf(m.max_height, 1.2))
		await frames(2)
		check("%s (%s) önünde yer yok" % [m.tag, m.room], await _go(me, s))
		var o := s.offer(me)
		check("%s (%s) önerilmiyor" % [m.tag, m.room], o != null and not o.blocker)
		await _hide(me, s)
		check("%s (%s) içine girilmedi" % [m.tag, m.room], stage.interaction.hiding.is_hidden(1))
		check("%s (%s) noktadan uzak" % [m.tag, m.room], me.global_position.distance_to(m.global_position) < 2.0)
		await _hide(me, s)
		check("%s (%s) içinden çıkılmadı" % [m.tag, m.room], not stage.interaction.hiding.is_hidden(1))

func test_height_limits() -> void:
	var chest := stage.spot(&"chest")
	await _go(me, chest)
	var o := chest.offer(me)
	equal("sandık normal boya dar", o.blocker, InteractOffer.TOO_TALL)
	near("sığan boy", o.needed_height, Tuning.HIDE_MAX[&"chest"])
	await _hide(me, chest)
	check("sığmadan girdi", not stage.interaction.hiding.is_hidden(1))
	stage.set_height(me, Tuning.HIDE_MAX[&"chest"])
	await frames(30)
	await _hide(me, chest)
	check("kısalınca sığar", stage.interaction.hiding.is_hidden(1))
	var curtain := stage.spot(&"curtain")
	stage.set_height(friend, Tuning.HEIGHT_MAX)
	await frames(60)
	await _go(friend, curtain)
	await _hide(friend, curtain)
	check("en uzun oyuncu perdeye sığar", stage.interaction.hiding.is_hidden(2))

func test_hidden_player_is_out_of_the_way() -> void:
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	var before := me.global_position
	await _hide(me, s)
	equal("girme haberi", stage.seen(&"hide_entered"), [[s.spot_id, 1]])
	await _check_swing("girerken", s)
	equal("kimseye çarpmaz", me.collision_layer, 0)
	check("panjurun ardında görünür", me.visible)
	me.move_input = Vector2(0, -1)
	await frames(30)
	me.move_input = Vector2.ZERO
	near("içeride kıpırdamaz", me.global_position.distance_to(s.inside_position()), 0.0, 0.01)
	check("dışarı bakar", InteractRules.forward(me).dot(s.global_basis.z) > 0.99)
	await _go(friend, s)
	equal("dolu yere ikinci kişi girmez, kapağını tutar", s.offer(friend).action, InteractOffer.HOLD_SHUT)
	friend.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[1].global_position)
	await frames(3)
	await _hide(me, s)
	equal("çıkma haberi", stage.seen(&"hide_exited"), [[s.spot_id, 1]])
	near("girdiği yere çıkar", me.global_position.distance_to(before), 0.0, 0.2)
	await _check_swing("çıkarken", s)
	check("görünür", me.visible and me.collision_layer == BodyTuning.LAYER_PLAYER)
	me.move_input = Vector2(0, -1)
	await frames(30)
	check("yeniden yürür", me.global_position.distance_to(before) > 0.3)
	equal("yer boşaldı", s.occupant, 0)

func _check_swing(what: String, s: HideSpot) -> void:
	await frames(12)
	var doors := s._parts.keys().map(func(door: Node3D) -> float: return absf(door.rotation.y))
	check("%s iki kanat da açılır: %s" % [what, doors], doors.min() > 1.0)
	await frames(36)
	doors = s._parts.keys().map(func(door: Node3D) -> float: return absf(door.rotation.y))
	check("%s arkasından kapanır: %s" % [what, doors], doors.max() < 0.01)

## Panjurlu dolaptaki ve yatağın altındaki görünür; sandıktaki ve perdedeki görünmez.
func test_who_can_be_seen_inside() -> void:
	stage.set_height(me, 1.0)
	for tag: StringName in HideSpot.STYLES:
		var s := stage.spot(tag)
		await _go(me, s)
		await _hide(me, s)
		equal("%s" % tag, me.visible, tag in [&"wardrobe", &"bed"])
		await _hide(me, s)
		check("%s: çıkınca görünür" % tag, me.visible)

## Yatağın altından bakanın başı her boyda ön kenarın gerisinde kalır. Gövdesi, saklanma haberinden sonra
## kurulan (oyuna sonradan katılanın gördüğü) da yatarken bulunur.
func test_friend_lies_under_the_bed() -> void:
	var s := stage.spot(&"bed")
	for height: float in [0.3, 1.0, Tuning.HIDE_MAX[&"bed"]]:
		for late: bool in [false, true]:
			var who := "%.2f m%s" % [height, ", gövdesi sonradan kuruldu" if late else ""]
			var body: PlayerBody
			if not late:
				body = stage.player(3, s.inside_position(), HeistStage.THIEF)
				stage.set_height(body, height)
			EventBus.hide_entered.emit(s.spot_id, 3)
			await frames(3)
			if late:
				body = stage.player(3, s.inside_position(), HeistStage.THIEF)
				stage.set_height(body, height)
			await frames(60)
			var view: ThiefView = body.get_node("ThiefView")
			var head := s.to_local(view.bone_socket(&"Head").global_position)
			check(who + ": başı %.2f m yukarıda, %.2f m önde" % [head.y, head.z],
					head.y < 0.4 and head.z > 0.8 and head.z < s.style().depth - 0.2)
			check(who + ": yatar", view.clips.is_playing(&"hide_bed") and not view.clips.is_playing(&"hide_wardrobe"))
			EventBus.hide_exited.emit(s.spot_id, 3)
			await frames(40)
			check(who + ": çıkınca doğrulur", not view.clips.is_playing(&"hide_bed") and view.global_basis.y.y > 0.99)
			body.free()

## Göz, içerideki boya göre panjurun bir aralığına denk gelir ve dolabın içinde kalır.
func test_eye_looks_through_the_louvres() -> void:
	var s := stage.spot(&"wardrobe")
	for height: float in [0.5, 0.9, 1.2, 1.5, 1.85, 2.0]:
		var eye := s.to_local(s.eye_position(height - BodyTuning.EYE_BELOW_TOP))
		var gap := (eye.y - HideSpot.GAP.x) / HideSpot.GAP.y
		near("%.2f m: aralığın ortasında" % height, gap, roundf(gap), 0.01)
		check("%.2f m: %.2f m yükseklikte" % [height, eye.y], absf(eye.y - (height - BodyTuning.EYE_BELOW_TOP + 0.10)) < 0.1 or eye.y >= 1.86)
		check("%.2f m: kapağın gerisinde" % height, eye.z < s.style().depth - 0.1)

## Kapak kapalıyken, aralıkken ve sahip onu yoklarken gözün önünü yerin kendi modeli (kilit, dikme, panjur) kapatmaz.
func test_the_spot_does_not_block_its_own_view() -> void:
	stage.set_height(me, 1.2)
	for tag: StringName in HideSpot.STYLES:
		var s := stage.spot(tag)
		await _go(me, s)
		await _hide(me, s)
		for pose: int in [0, HideSpot.AJAR]:
			stage.interaction.request_hide_pose(1, pose)
			await frames(60)
			equal("%s, durum %d: önü kapalı açılar" % [tag, s.state], _blocked_looks(s), [] as Array[int])
		stage.interaction.request_hide_pose(1, 0)
		await frames(40)
		EventBus.hide_spot_checked.emit(s.spot_id, HideSpot.HANDLE)
		for i in 6:
			await frames(9)
			equal("%s, sahip yokluyor: önü kapalı açılar" % tag, _blocked_looks(s), [] as Array[int])
		EventBus.hide_spot_checked.emit(s.spot_id, 0)
		await frames(3)
		await _hide(me, s)

## Dümdüz ve 15 dereceye kadar yana bakınca yerin modeline takılan açılar.
func _blocked_looks(s: HideSpot) -> Array[int]:
	var eye := s.eye_position(me.height - BodyTuning.EYE_BELOW_TOP)
	var blocked: Array[int] = []
	for yaw in range(-15, 16, 5):
		var far := eye + s.global_basis * Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw)) * 1.5
		for part: MeshInstance3D in s.marker.find_children("*", "MeshInstance3D", true, false):
			var inside := part.global_transform.affine_inverse()
			if part.mesh.generate_triangle_mesh().intersect_segment(inside * eye, inside * far):
				blocked.append(yaw)
				break
	return blocked

func test_breath_runs_out_and_comes_back() -> void:
	var b := Breath.new()
	var held := 0.0
	while not b.tick(0.1, true) and held < 60.0:
		held += 0.1
	near("dolu ciğerle", held, InteractTuning.BREATH_HOLD, 0.2)
	check("soluk soluğa", b.winded and not b.holding)
	check("hemen yeniden tutamaz", not b.tick(0.1, true) and not b.holding)
	var rest := 0.0
	while not b.holding and rest < 60.0:
		b.tick(0.1, true)
		rest += 0.1
	near("biraz dinlenince tutar", rest, InteractTuning.BREATH_RECOVERED * InteractTuning.BREATH_REFILL, 0.4)
	check("bırakınca dolar", not b.tick(InteractTuning.BREATH_REFILL, false) and b.air == 1.0)

## Nefes tutmak ve kapağı aralamak yerin durumunda görünür; nefesi yetmeyenin soluğu duyulur.
func test_holding_breath_and_opening_the_door_a_crack() -> void:
	var s := stage.spot(&"wardrobe")
	var door := s.marker.find_child("wardrobe_door_right", true, false) as Node3D
	stage.interaction.request_hide_pose(1, HideSpot.HOLDING)
	await _go(me, s)
	await _hide(me, s)
	equal("dışarıdayken istenen sayılmaz", s.state, 0)
	stage.interaction.request_hide_pose(1, HideSpot.AJAR)
	await frames(30)
	equal("kapak aralık", s.state, HideSpot.AJAR)
	near("kapağın açısı", door.rotation.y, HideSpot.PARTS["wardrobe_door_right"][2], 0.02)
	stage.interaction.request_hide_pose(1, HideSpot.HOLDING)
	await frames(30)
	equal("nefesini tutuyor", s.state, HideSpot.HOLDING)
	near("kapak örtük", door.rotation.y, 0.0, 0.02)
	stage.log.clear()
	stage.interaction.hiding._breaths[1].air = 0.05
	await frames(ceili(0.05 * InteractTuning.BREATH_HOLD * 60.0) + 5)
	equal("nefesi yetmedi", s.state, HideSpot.WINDED)
	var gasps := stage.seen(&"noise_made").filter(func(e: Array) -> bool: return e[2] == EventBus.NoiseKind.VOICE)
	equal("soluğu bir kez duyulur", gasps.map(func(e: Array) -> float: return e[1]), [InteractTuning.GASP_LOUDNESS])
	await _hide(me, s)
	await frames(2)
	equal("çıkınca biter", [s.state, stage.interaction.hiding.is_hidden(1)], [0, false])

## Sahip kapağı tutunca çarpılabilir, açınca iş işten geçer; uzaktaki oyuncuya küçük bir pay verilir.
func test_slamming_the_door_on_the_owner() -> void:
	var slams: Array = []
	var note := func(spot_id: int, id: int) -> void: slams.append([spot_id, id])
	EventBus.hide_slammed.connect(note)
	stage.set_height(me, 1.0)
	for tag: StringName in HideSpot.STYLES:
		var s := stage.spot(tag)
		await _go(me, s)
		await _hide(me, s)
		equal("%s: rahatken" % tag, s.offer(me).action, InteractOffer.LEAVE_HIDE)
		EventBus.hide_spot_checked.emit(s.spot_id, HideSpot.HANDLE)
		await frames(2)
		equal("%s: sahip tutunca" % tag, s.offer(me).action, InteractOffer.SLAM if s.has_door() else InteractOffer.LEAP)
		EventBus.hide_spot_checked.emit(s.spot_id, HideSpot.OPENED)
		await frames(2)
		equal("%s: açınca geç" % tag, s.offer(me), null)
		check("%s: uzaktakinin tuşu yolda olabilir" % tag, s.offer(me, InteractTuning.HOST_SLACK) != null)
		EventBus.hide_spot_checked.emit(s.spot_id, HideSpot.HANDLE)
		await frames(2)
		slams.clear()
		await _hide(me, s)
		equal("%s: çarptı" % tag, slams, [[s.spot_id, 1]])
		check("%s: dışarıda" % tag, not stage.interaction.hiding.is_hidden(1) and me.visible)
		await frames(2)
		equal("%s: kapak açık kalır" % tag, s.state, HideSpot.SLAMMED)
		await frames(ceili(InteractTuning.SLAM_TIME * 60.0) + 2)
		equal("%s: sonra kapanır" % tag, s.state, 0)
	EventBus.hide_slammed.disconnect(note)

func test_large_item_stays_outside() -> void:
	var big := stage.large_item()
	await stage.grab(me, big)
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	check("saklandı", stage.interaction.hiding.is_hidden(1))
	equal("büyük eşya dışarıda", big.state, GameItem.State.LOOSE)

func test_caught_player_goes_to_cell_and_is_freed() -> void:
	var cells := stage.level.markers(LevelMarker.Kind.CELL)
	var i := stage.low_item()
	await stage.grab(me, i)
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	EventBus.player_caught.emit(1)
	await frames(5)
	check("saklandığı yerden çıktı", not stage.interaction.hiding.is_hidden(1) and me.visible)
	check("hücrede: %s" % me.global_position, me.global_position.distance_to(cells[0].global_position) < 1.5)
	equal("eşyası düştü", i.state, GameItem.State.LOOSE)
	check("eşya yakalandığı yerde", i.global_position.distance_to(s.global_position) < 2.5)
	var door := stage.interaction.jail.door
	me.teleport(_inside_cell(door))
	await frames(3)
	equal("içeriden açılmaz", door.offer(me).blocker, InteractOffer.LOCKED_IN)
	stage.interaction.request_interact(1, door.key)
	equal("kapı kapalı", door.state, Door.CLOSED)
	me.move_input = Vector2(0, -1)
	me.rotation.y = atan2(me.global_position.x - door.global_position.x, me.global_position.z - door.global_position.z)
	await frames(60)
	me.move_input = Vector2.ZERO
	check("kapıdan geçemez", stage.level.room_at(me.global_position) == cells[0].room)
	friend.teleport(door.global_position * 2.0 - _inside_cell(door))
	await frames(3)
	var o := door.offer(friend)
	equal("arkadaş kurtarabilir", [o.action, o.blocker], [InteractOffer.FREE, &""])
	stage.interaction.request_interact(2, door.key)
	await frames(3)
	equal("kurtuldu", stage.seen(&"player_freed"), [[1]])
	check("zindan boş", stage.interaction.jail.is_empty())
	me.move_input = Vector2(0, -1)
	friend.teleport(stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[1].global_position)
	await frames(60)
	check("dışarı yürüyebilir", stage.level.room_at(me.global_position) != cells[0].room)

func _inside_cell(door: Door) -> Vector3:
	var to_cell := stage.level.markers(LevelMarker.Kind.CELL)[0].global_position - door.global_position
	var out := door.global_basis.z * signf(door.global_basis.z.dot(to_cell))
	return door.global_position + out * 0.8 + Vector3.UP * 0.05

func test_rejoining_does_not_escape_jail() -> void:
	EventBus.player_caught.emit(1)
	await frames(2)
	EventBus.player_left.emit(1)
	me.free()
	EventBus.player_rejoined.emit(1, 7)
	var back := stage.player(7, stage.level.markers(LevelMarker.Kind.PLAYER_SPAWN)[0].global_position)
	await frames(5)
	check("dönen oyuncu hücrede", stage.interaction.jail.has(7))
	check("taşındı", back.global_position.distance_to(stage.level.markers(LevelMarker.Kind.CELL)[0].global_position) < 1.5)

func _any_door() -> Door:
	for m in stage.level.markers(LevelMarker.Kind.DOOR):
		if m.tag == &"door":
			return stage.interaction.thing(StringName("door:%d" % m.id))
	return null

func test_doors() -> void:
	var door := _any_door()
	var out := door.global_basis.z
	me.teleport(door.global_position + out * 1.0 + Vector3.UP * 0.05)
	me.rotation.y = atan2(out.x, out.z)
	await frames(5)
	var far := door.global_position - out * 1.0 + Vector3.UP * 1.2
	check("kapalı kapı görüşü keser", TransferRules.wall_between(me.get_world_3d().direct_space_state, me.global_position + Vector3.UP * 1.2, far))
	me.move_input = Vector2(0, -1)
	await frames(60)
	check("kapalı kapıdan geçilmez", (me.global_position - door.global_position).dot(out) > 0.0)
	equal("açılabilir", door.offer(me).action, InteractOffer.OPEN)
	stage.interaction.request_interact(1, door.key)
	await frames(60)
	check("açık kapıdan geçilir", (me.global_position - door.global_position).dot(out) < 0.0)
	me.move_input = Vector2.ZERO
	me.teleport(door.global_position + Vector3.UP * 0.05)
	await frames(3)
	equal("ağzında biri varken kapanmaz", door.offer(me).blocker, InteractOffer.DOORWAY)
	me.teleport(door.global_position - out * 1.0 + Vector3.UP * 0.05)
	await frames(3)
	stage.interaction.request_interact(1, door.key)
	equal("kapanır", door.state, Door.CLOSED)
	var cat := Node3D.new()
	cat.add_to_group(&"creatures")
	stage.add_child(cat)
	cat.global_position = door.global_position + out * 0.8
	await frames(3)
	equal("canlıya kendiliğinden açılır", door.state, Door.OPEN)

func test_heist_end_empties_hiding_places() -> void:
	var s := stage.spot(&"wardrobe")
	await _go(me, s)
	await _hide(me, s)
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	await frames(2)
	check("soygun bitince çıkar", not stage.interaction.hiding.is_hidden(1) and me.visible)
	EventBus.phase_changed.emit(EventBus.Phase.LOBBY, 2)
	await frames(2)
	equal("yeni günde yerler silinir", stage.interaction.hiding.spot(0), null)
