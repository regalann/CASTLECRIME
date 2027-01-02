class_name CastleAtmosphere
extends Node3D
## Günün şatosunun gökyüzü, ay ışığı, alevleri, havası ve rengi. Sahnede bir tane olur, menüde de çalışır.
## `EventBus.castle_ready` gelince sahnedeki şatoyu kendisi bulup giydirir. Başka yerde `dress(şato, gün)` çağrılır.

enum Quality { LOW, MEDIUM, HIGH }

## Gölge düşüren alev sayısı. Sahibin feneriyle birlikte `CastleLights.SHADOW_ROOM`u geçmez.
const SHADOWS: Dictionary[Quality, int] = { Quality.LOW: 1, Quality.MEDIUM: 5, Quality.HIGH: 7 }
const MSAA: Dictionary[Quality, Viewport.MSAA] = {
	Quality.LOW: Viewport.MSAA_DISABLED, Quality.MEDIUM: Viewport.MSAA_2X, Quality.HIGH: Viewport.MSAA_4X,
}
## Sahibin durumuna göre evin telaşı.
const ALARM: Dictionary[EventBus.OwnerState, float] = {
	EventBus.OwnerState.SLEEPING: 0.0,
	EventBus.OwnerState.RETURNING: 0.35,
	EventBus.OwnerState.SEARCHING: 0.7,
	EventBus.OwnerState.CHASING: 1.0,
}
## Ay gölgesinin kademesi ve uzaklığı (m). Ay gölgesi her karede yeniden çizilir, en pahalı iş odur.
const MOON_SPLITS: Dictionary[Quality, DirectionalLight3D.ShadowMode] = {
	Quality.LOW: DirectionalLight3D.SHADOW_ORTHOGONAL, Quality.MEDIUM: DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS, Quality.HIGH: DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
}
const MOON_REACH: Dictionary[Quality, float] = { Quality.LOW: 28.0, Quality.MEDIUM: 45.0, Quality.HIGH: 60.0 }
## Üç boyutlu görüntünün ekrana oranı; arayüz hep tam çözünürlüktedir.
const SHARPNESS: Dictionary[Quality, float] = { Quality.LOW: 0.75, Quality.MEDIUM: 1.0, Quality.HIGH: 1.0 }
## Uzaktaki model, sadeleşince ekranda bu kadar noktadan az kayacaksa sadeleşir. İkide karedeki üçgenin beşte biri azalır.
const LOD_PIXELS: Dictionary[Quality, float] = { Quality.LOW: 2.0, Quality.MEDIUM: 1.0, Quality.HIGH: 1.0 }
const GROUP := &"castle_atmosphere"
## Bundan yüksek oda iki katlıdır: meşaleler üst yarısına yetmez, tavana yakın dolgu ışığı konur.
const TALL_ROOM := 5.0     # m
const FILL_EVERY := 8.0    # m, dolgu ışıklarının aralığı
const FILL_BELOW_CEILING := 1.7
const FILL_CLEARANCE := 1.0
const FILL_STEPS := 16     # yarımşar adımla en çok bu kadar kayar
const CORNERS: Array[Vector3] = [Vector3(1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, 1), Vector3(-1, 0, -1)]
const ALARM_SPEED := 0.6   # /sn
const SINK_SPEED := 7.0    # /sn, baş suya girince görüşün bulanması
const POWER_SPEED := 1.25  # /sn, elektrik kesilince ışıkların sönmesi; ani yanıp sönme göz yorar
const DAWN_TIME := 150.0   # sn, soygunun son bu kadarında gün ağarır
const DAWN_STEP := 0.02    # gök her saniye değil, bu kadar değişince boyanır
## Seviye masasının ışık noktaları (LevelMarker, `tag`: torch, chandelier, fireplace).
const LIGHT_GROUP := &"level_light"

@export var quality := Quality.MEDIUM:
	set(value):
		quality = value
		_frames.restart()
		_apply_quality()
## Açıkken kalite ekran kartına göre başlar, oyun yavaşlarsa bir kademe iner. Oyuncu seçince kapanır.
@export var auto_quality := true

var theme: CastleTheme
var air := CastleAir.new()
var lights: CastleLights
var zones: HazardZones
var skyline: CastleSkyline
var shelter: MoonShelter

var _frames := FrameWatch.new()
var _alarm_target := 0.0
var _power_target := 1.0
## Şatoya bağlı olan her şey; şato değişince birlikte silinir.
var _dressing: Node3D
var _trophies: Trophies
var _shopping: ShoppingSparks
## Son `hideout_changed`; şatodayken de durur.
var _hideout := {}

func _ready() -> void:
	add_to_group(GROUP)
	if auto_quality:
		quality = Quality.LOW if CastleAir.is_old_card() else quality_for(RenderingServer.get_video_adapter_type())
	CastleOccluders.watch(get_viewport())
	CastleLights.share_shadow_room(get_viewport())
	add_child(air)
	EventBus.castle_ready.connect(_on_castle_ready)
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.session_ended.connect(_on_session_ended)
	EventBus.hideout_changed.connect(_on_hideout_changed)
	EventBus.owner_state_changed.connect(func(state: EventBus.OwnerState) -> void: _alarm_target = ALARM[state])
	EventBus.heist_time_changed.connect(_on_heist_time)
	EventBus.power_changed.connect(func(on: bool) -> void: _power_target = float(on))
	if theme == null:
		use_theme(CastleThemes.for_day(1))

## Ayar ekranı bunu çağırır.
func choose_quality(value: Quality) -> void:
	auto_quality = false
	quality = value

static func quality_for(adapter: RenderingDevice.DeviceType) -> Quality:
	if adapter in [RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU, RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU, RenderingDevice.DEVICE_TYPE_CPU]:
		return Quality.LOW
	return Quality.MEDIUM

func _on_castle_ready(day: int) -> void:
	var castle := find_castle()
	if castle:
		dress(castle, day)
		_paint_doors.call_deferred()
		_disguise_mimics.call_deferred()
		_shelter_things.call_deferred()

## Kapıları etkileşim masası aynı sinyalde kurar; o bitince boyanırlar.
func _paint_doors() -> void:
	var skin: Material = Railings.paint(theme, LowPoly.model(DoorLeaf.part(theme, false))) if theme.door != &"" else null
	for door: Door in get_tree().root.find_children("*", "Door", true, false):
		CastlePaint.apply(door, theme)
		DoorLeaf.fit(door, theme, skin)
		DoorCover.over(door)
		if door is HeightGate:
			GateFrame.fit(door, Treasury.is_behind(find_castle(), door))
			GateKeeper.fit(door)
	for leaf: MeshInstance3D in get_tree().root.find_children(VoiceDoorBack.LEAF, "MeshInstance3D", true, false):
		VoiceDoorBack.fit(leaf, theme.wood)
		VoiceDoorFace.fit(leaf)

func _disguise_mimics() -> void:
	for view: MimicView in get_tree().root.find_children("*", "MimicView", true, false):
		HidingLooks.disguise(view, theme)

## Öteki masaların `castle_ready` gelince kurdukları da ay görmüyorsa ayın gölgesine girmez.
func _shelter_things() -> void:
	if shelter == null:
		return
	var game := get_tree().root
	for fixture: Interactable in game.find_children("*", "Interactable", true, false):
		shelter.cover(fixture, MoonShelter.SWING, true)
	for obstacles: Obstacles in game.find_children("*", "Obstacles", true, false):
		shelter.cover(obstacles, MoonShelter.MARGIN, true)
	for group: StringName in [GameItem.GROUP, &"creatures"]:
		for piece: Node3D in get_tree().get_nodes_in_group(group):
			shelter.watch(piece)

func _on_session_ended(_reason: StringName) -> void:
	undress()
	_hideout = {}
	Trophies.seen = -1

## Üssün hâli evre değişirken, üs daha kurulmadan gelir; o yüzden saklanır.
func _on_hideout_changed(state: Dictionary) -> void:
	_hideout = state
	if _trophies:
		_trophies.show_state(state)
		_shopping.show_state(state, false)

## Yeni günde şato baştan kurulur; eskisinin ışıkları boşlukta asılı kalmasın.
func _on_phase_changed(phase: EventBus.Phase, _day: int) -> void:
	if phase == EventBus.Phase.LOBBY:
		undress()

## Sahnedeki şato. Doğma noktaları her şatoda vardır, onlardan yukarı çıkılır.
func find_castle() -> Level:
	var node := get_tree().get_first_node_in_group(LevelMarker.GROUPS[LevelMarker.Kind.PLAYER_SPAWN])
	while node and node is not Level:
		node = node.get_parent()
	return node

func undress() -> void:
	if _dressing:
		_dressing.queue_free()
	_dressing = null
	lights = null
	zones = null
	skyline = null
	shelter = null
	_trophies = null
	_shopping = null
	air.alarm = 0.0
	_alarm_target = 0.0
	air.power = 1.0
	_power_target = 1.0

## Kurulmuş şatoyu giydirir. Yeniden çağrılınca eskisini siler; şato sahneden kalkınca süsleri de kalkar.
func dress(castle: Level, day: int) -> void:
	if not castle.tree_exiting.is_connected(undress):
		castle.tree_exiting.connect(undress)
	var open_areas: Array[AABB] = []
	var pits: Array[Rect2] = []
	var bounds := AABB()
	for r in castle.layout.rooms:
		var room := castle.global_transform * AABB(Vector3(r.rect.position.x, r.floor_y(), r.rect.position.y), Vector3(r.rect.size.x, 4, r.rect.size.y))
		bounds = room if bounds.size == Vector3.ZERO else bounds.merge(room)
		if r.open_sky:
			open_areas.append(room)
		if r.floor_y() < 0.0:
			pits.append(Rect2(room.position.x, room.position.z, room.size.x, room.size.z))
	var lamps: Array[Marker3D] = []
	var switched := _switched_lights(castle)
	lamps.assign(get_tree().get_nodes_in_group(LIGHT_GROUP).filter(func(m: Node) -> bool:
		return castle.is_ancestor_of(m) and m.get(&"id") not in switched))
	dress_with(castle, day, lamps, open_areas)
	shelter = MoonShelter.over(castle, air.moon)
	_dressing.add_child(shelter)
	add_surroundings(bounds, pits, day != Castles.HIDEOUT)
	var hazards: Array[Marker3D] = []
	hazards.assign(get_tree().get_nodes_in_group(HazardZones.GROUP).filter(castle.is_ancestor_of))
	add_hazards(hazards, castle.global_transform)
	if day == Castles.HIDEOUT:
		_furnish_hideout(castle)
	else:
		_furnish(castle)
	var lamp_spots: Array[Vector3] = []
	for m in lamps:
		lamp_spots.append(castle.to_local(m.global_position))
	for crown in Treasury.crowns(castle.layout):
		lamp_spots.append(crown.origin)
	for spot in fill_spots(castle.layout, lamp_spots):
		lights.add_lamp(&"fill", castle.global_transform * Transform3D(Basis.IDENTITY, spot))
	# Işık noktası olmayan şato karanlık kalmasın.
	if lamps.is_empty():
		for r in castle.layout.rooms:
			if not r.open_sky:
				var center := r.rect.get_center()
				lights.add_lamp(&"chandelier", castle.global_transform * Transform3D(Basis.IDENTITY, Vector3(center.x, r.floor_y() + minf(r.height - 0.6, 4.4), center.y)))

## Şatonun planına bakarak eklenenler: kirişler, flamalar, hazine odası, halılar, afişler, avlunun bitkisi, kuleler,
## gece canlıları, ayak izleri, pencerelerden süzülen ay ve kımıldayan süsler.
func _furnish(castle: Level) -> void:
	skyline = CastleSkyline.new()
	var puddles := Puddles.new()
	var works := FloorWorks.new()
	var rails := Railings.new()
	rails.castle = castle
	var cases := Doorcases.new()
	cases.castle = castle
	var riches := Treasury.new()
	riches.lights = lights
	var storm := FarLightning.new()
	storm.air = air
	_put(castle, [CastleLedges.new(), StairBacks.new(), WallHangings.new(), riches, FloorRugs.new(), FloorLitter.new(), Cobwebs.new(), CeilingHangings.new(), RoomLines.new(), RoomHeaps.new(), works, PillarWraps.new(), Mascots.new(), rails, cases, Centerpieces.new(), CellDoodles.new(), WantedPosters.new(), WallPegs.new(), WallTrinkets.new(), WindowCurtains.new(), TableRunners.new(), MouseHouse.new(), YardMeadow.new(), FlowerBeds.new(), SteppingStones.new(), YardWalls.new(), Gargoyles.new(), puddles, NightLife.new(), ShootingStars.new(), storm, skyline])
	RoomFloors.clear_ground(castle, castle.layout, FloorWorks.boxes(works.laid))
	shelter.cover(rails)
	shelter.cover(cases)
	for water in zones.waters:
		var marks := TideMarks.new()
		_dressing.add_child(marks)
		marks.setup(castle, water, puddles)
	_let_live(castle, puddles)

## Üs şato değildir: kulesi, hazinesi, zindanı yoktur; dışını değirmen ve kır tamamlar.
func _furnish_hideout(castle: Level) -> void:
	var country := Countryside.new()
	_trophies = Trophies.new()
	_shopping = ShoppingSparks.new()
	var cases := Doorcases.new()
	cases.castle = castle
	_put(castle, [CastleLedges.new(), StairBacks.new(), cases, WallHangings.new(), Cobwebs.new(), CeilingHangings.new(), MouseHouse.new(), YardMeadow.new(), SteppingStones.new(), YardWalls.new(), NightLife.new(), ShootingStars.new(), MillHouse.new(), FairyLights.new(), TableCards.new(), DartHits.new(), _trophies, _shopping, country])
	_let_live(castle, null)
	if _hideout:
		country.show_castle(_hideout.get("castle", 0))
		_trophies.show_state(_hideout)
		_shopping.show_state(_hideout, true)

func _put(castle: Level, parts: Array[Node3D]) -> void:
	for part in parts:
		_dressing.add_child(part)
		part.global_transform = castle.global_transform
		part.call(&"setup", castle.layout, theme)

## Mobilyaların farklı eşleri, ayak izleri, pencerelerden süzülen ışık, kımıldayan süsler ve aynalar.
func _let_live(castle: Level, puddles: Puddles) -> void:
	PieceLooks.vary(castle)
	var prints := Footprints.new()
	prints.zones = zones
	prints.puddles = puddles
	_put(castle, [prints])
	var shafts := MoonShafts.new()
	_dressing.add_child(shafts)
	shafts.global_transform = castle.global_transform
	shafts.setup(castle.layout, air.moon, castle.global_basis)
	var pieces := LivingPieces.new()
	pieces.zones = zones
	_dressing.add_child(pieces)
	pieces.setup(castle, lights)
	var mirrors := Mirrors.new()
	_dressing.add_child(mirrors)
	mirrors.global_transform = castle.global_transform
	mirrors.setup(castle, _dressing, theme, air, lights)

## Yüksek odaların üst yarısını aydınlatacak noktalar. `lamps`: ışık noktalarının yerleri; hepsi şatonun
## kendi konumundadır. Tepesinde zaten avize olan yer atlanır.
static func fill_spots(layout: LevelLayout, lamps: Array[Vector3]) -> Array[Vector3]:
	var spots: Array[Vector3] = []
	for r in layout.rooms:
		if r.open_sky or r.height < TALL_ROOM:
			continue
		var count := Vector2i((r.rect.size / FILL_EVERY).ceil())
		for x in count.x:
			for z in count.y:
				var at := r.rect.position + r.rect.size * Vector2(x + 0.5, z + 0.5) / Vector2(count)
				var spot := _clear_of_walls(layout, r, Vector3(at.x, r.floor_y() + r.height - FILL_BELOW_CEILING, at.y))
				var lit := not spot.is_finite()
				for lamp in lamps:
					if lamp.y > r.floor_y() + TALL_ROOM - 1.0 and Vector2(lamp.x - spot.x, lamp.z - spot.z).length() < FILL_EVERY / 2.0:
						lit = true
				if not lit:
					spots.append(spot)
	return spots

## Duvarın içine denk gelen ışık taşın üstünde kör edici bir leke yapar; duvardan ayrılacak kadar kayar. Köşeli
## odanınki yan odaya düşebilir, orada kalır: o oda da onunla aydınlanır. Şatonun dışına düşen kendi odasına
## döner, orada yer yoksa hiç konmaz (`Vector3.INF`).
static func _clear_of_walls(layout: LevelLayout, room: LevelLayout.Room, spot: Vector3) -> Vector3:
	if _open_around(layout, spot):
		return spot
	var best := Vector3.INF
	var nearest := INF
	for x in range(-FILL_STEPS, FILL_STEPS + 1):
		for z in range(-FILL_STEPS, FILL_STEPS + 1):
			var at := spot + Vector3(x, 0.0, z) * FILL_CLEARANCE * 0.5
			var own := _above(layout, at) == room
			var far := at.distance_to(spot) + (0.0 if own else 0.01)
			if far < nearest and (own or far < FILL_CLEARANCE * 2.0) and _open_around(layout, at):
				nearest = far
				best = at
	return best

## Noktanın bir metre çevresi aynı odada mı?
static func _open_around(layout: LevelLayout, at: Vector3) -> bool:
	var home := _above(layout, at)
	return home != null and CORNERS.all(func(way: Vector3) -> bool: return _above(layout, at + way * FILL_CLEARANCE) == home)

static func _above(layout: LevelLayout, at: Vector3) -> LevelLayout.Room:
	return layout.occupant(floori(at.y / LevelLayout.STOREY), floori(at.x / LevelLayout.CELL), floori(at.z / LevelLayout.CELL))

## Kolla yakılan avizelerin numaraları. Onlar sönük başlar, ışıklarını etkileşim masası açar.
func _switched_lights(castle: Level) -> Array[int]:
	var ids: Array[int] = []
	for lever in castle.markers(LevelMarker.Kind.SWITCH):
		if lever.settings.has("light"):
			ids.append(lever.settings["light"])
	return ids

## Level olmayan sahneler için: ışık noktalarının `tag` alanı ve gökyüzüne açık kutular doğrudan verilir.
func dress_with(castle: Node3D, day: int, lamps: Array[Marker3D], open_areas: Array[AABB]) -> void:
	undress()
	use_theme(CastleThemes.for_day(day))
	_dressing = Node3D.new()
	_dressing.name = "Dressing"
	add_child(_dressing)
	lights = CastleLights.new()
	lights.use_theme(theme)
	_dressing.add_child(lights)
	for m in lamps:
		lights.add_lamp(m.get(&"tag"), m.global_transform)
		if m.get(&"tag") == &"torch":
			_drop_shadow(m.get(&"model"))
	PieceLooks.plant(castle, theme)
	PieceLooks.light(castle, theme)
	for m in lamps:
		var candles: Node = m.get(&"model").find_child(PieceLooks.FLAMES, true, false) if m.get(&"model") else null
		if candles:
			lights.add_candles(candles as MeshInstance3D)
	PieceLooks.shelve(castle, theme)
	PieceLooks.warm(castle, theme)
	CastlePaint.apply(castle, theme)
	if castle is Level:
		RoomWalls.apply(castle, (castle as Level).layout, theme)
		RoomFloors.apply(castle, (castle as Level).layout, theme)
		WallNotches.cut(castle, (castle as Level).layout)
	HidingLooks.dress(castle, theme)
	CastlePaint.upholster(castle, theme)
	WallHangings.fly(castle, theme)
	var roof := CastlePaint.roof(castle)
	if roof:
		_dressing.add_child(roof)
	var occluders := CastleOccluders.build(castle)
	if occluders:
		_dressing.add_child(occluders)
	var motes := CastleMotes.new()
	motes.setup(theme)
	_dressing.add_child(motes)
	if theme.weather != CastleTheme.Weather.CLEAR:
		for area in open_areas:
			var weather := CastleWeather.new()
			_dressing.add_child(weather)
			weather.setup(theme, area)
	_apply_quality()

## Alev meşalenin hemen önündedir: kendi kolunun gölgesi duvara dev bir pençe gibi düşerdi.
func _drop_shadow(torch: Node3D) -> void:
	if torch:
		for mesh: MeshInstance3D in torch.find_children("*", "MeshInstance3D", true, false):
			mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func add_surroundings(bounds: AABB, pits: Array[Rect2] = [], forest := true) -> void:
	var outside := CastleSurroundings.new()
	_dressing.add_child(outside)
	outside.setup(theme, bounds, pits, forest)

func add_hazards(hazards: Array[Marker3D], castle_transform := Transform3D.IDENTITY) -> void:
	zones = HazardZones.new()
	_dressing.add_child(zones)
	zones.build(hazards, theme, castle_transform)

func use_theme(value: CastleTheme) -> void:
	theme = value
	air.use_theme(theme)
	_apply_quality()

func _apply_quality() -> void:
	tune(air, quality)
	if is_inside_tree():
		get_viewport().msaa_3d = MSAA[quality]
		get_viewport().scaling_3d_scale = SHARPNESS[quality]
		get_viewport().mesh_lod_threshold = LOD_PIXELS[quality]
		get_tree().call_group(StageScreen.SCREENS, &"match_quality")
	if lights:
		lights.shadow_count = SHADOWS[quality]

## Göğün ve ay gölgesinin kaliteye bağlı ayarları.
static func tune(sky: CastleAir, level: Quality) -> void:
	sky.environment.glow_enabled = level != Quality.LOW
	sky.environment.ssao_enabled = level != Quality.LOW
	sky.environment.volumetric_fog_enabled = level == Quality.HIGH
	sky.moon.directional_shadow_mode = MOON_SPLITS[level]
	sky.moon.directional_shadow_max_distance = MOON_REACH[level]

## Süre azaldıkça gökyüzü ağarır: pencereye bakan, gitme vaktinin geldiğini görür.
func _on_heist_time(seconds_left: int) -> void:
	var dawn := clampf(1.0 - seconds_left / DAWN_TIME, 0.0, 1.0)
	if absf(dawn - air.dawn) >= DAWN_STEP:
		air.dawn = dawn

## Başı suyun altında kalan oyuncu bulanık görür.
func _update_water_view(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	var under := zones != null and camera != null and zones.is_submerged(camera.global_position)
	var sunk := move_toward(air.sunk, float(under), delta * SINK_SPEED)
	if sunk != air.sunk:
		air.sunk = sunk

func _process(delta: float) -> void:
	_update_water_view(delta)
	if auto_quality and _dressing and quality > Quality.LOW and _frames.is_slow(delta):
		quality = (quality - 1) as Quality
	if air.power != _power_target:
		air.power = move_toward(air.power, _power_target, delta * POWER_SPEED)
		if lights:
			lights.power = air.power
		if skyline:
			skyline.power = air.power
	if air.alarm == _alarm_target:
		return
	air.alarm = move_toward(air.alarm, _alarm_target, delta * ALARM_SPEED)
	if lights:
		lights.alarm = air.alarm
	if skyline:
		skyline.alarm = air.alarm
