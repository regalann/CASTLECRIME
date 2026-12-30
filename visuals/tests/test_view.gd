extends TestCase
## Oyuncunun gözünden görünenler: süre biterken ağaran gök, saklanma yerinin içi, suyun altı.

const VISUALS := preload("res://visuals/visuals.tscn")

## Çalmayan kalp sesi; hep ilk vuruşundadır.
class Heart extends SoundLoop:
	func _ready() -> void:
		pass
	func _process(_delta: float) -> void:
		pass

var atmosphere: CastleAtmosphere
var peek: PeekView

func before_each() -> void:
	var visuals: Node3D = VISUALS.instantiate()
	add_child(visuals)
	atmosphere = visuals.get_node(^"Atmosphere")
	peek = (visuals.get_node(^"Effects") as WorldEffects).peek

func _dress(day: int) -> void:
	var castle := Node3D.new()
	add_child(castle)
	atmosphere.dress_with(castle, day, [], [])

func test_day_breaks_as_time_runs_out() -> void:
	_dress(1)
	var air := atmosphere.air
	var night := air.moon.light_color
	var last := 0.0
	for left in range(int(Tuning.HEIST_TIME), -1, -1):
		EventBus.heist_time_changed.emit(left)
		check("%d sn kala gün geri döndü" % left, air.dawn >= last)
		check("%d sn kala gök sıçradı" % left, air.dawn - last < 0.04)
		if left > CastleAtmosphere.DAWN_TIME:
			equal("%d sn kala gece" % left, air.dawn, 0.0)
		last = air.dawn
	check("süre bitti, gün ağarmadı", last > 0.95)
	check("ışık ısınmadı", air.moon.light_color.r > night.r and air.moon.light_color.b < night.b)
	# Yeni günün şatosu geceyle başlar.
	_dress(2)
	equal("yeni gün gece başlamadı", air.dawn, 0.0)
	equal("ay kendi rengine dönmedi", air.moon.light_color, atmosphere.theme.moonlight)

func test_dawn_alarm_and_water_mix_without_erasing_each_other() -> void:
	_dress(6)
	var air := atmosphere.air
	air.dawn = 1.0
	air.alarm = 1.0
	air.sunk = 1.0
	near("su altı sisi", air.environment.fog_density, CastleAir.UNDERWATER_FOG)
	check("su altı rengi", air.environment.fog_light_color.is_equal_approx(CastleAir.UNDERWATER_COLOR))
	air.sunk = 0.0
	near("sis eski hâline dönmedi", air.environment.fog_density, atmosphere.theme.fog_density)
	var alarmed := air.environment.ambient_light_energy
	air.alarm = 0.0
	check("telaş aydınlatmadı", alarmed > air.environment.ambient_light_energy)
	air.dawn = 0.0
	near("gece ışığı", air.environment.ambient_light_energy, atmosphere.theme.ambient_energy)

func _spot(tag: StringName, id: int) -> void:
	var marker := LevelMarker.new()
	marker.kind = LevelMarker.Kind.HIDE
	marker.tag = tag
	marker.id = id
	marker.add_to_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE])
	add_child(marker)

func _settle() -> void:
	await frames(ceili(PeekView.SLIDE_TIME * 60.0) + 5)
	await process_frames()

func test_only_the_hiding_player_sees_the_inside() -> void:
	for tag: StringName in Tuning.HIDE_MAX:
		check("%s için görüntü yok" % tag, PeekView.PLACES.has(tag))
	_spot(&"chest", 4)
	_spot(&"curtain", 5)
	EventBus.hide_entered.emit(4, Net.my_id() + 1)
	await _settle()
	check("başkası saklandı, benim ekranım kapandı", not peek.visible)
	for spot: Array in [[4, &"chest"], [5, &"curtain"]]:
		EventBus.hide_entered.emit(spot[0], Net.my_id())
		await _settle()
		check("%s görünmüyor" % spot[1], peek.visible)
		equal("saklanılan yer", peek.place(), PeekView.PLACES[spot[1]])
		EventBus.hide_exited.emit(spot[0], Net.my_id() + 1)
		await _settle()
		check("başkası çıktı, benim ekranım açıldı", peek.visible)
		EventBus.hide_exited.emit(spot[0], Net.my_id())
		await _settle()
		check("%s ekranda kaldı" % spot[1], not peek.visible)

## Kalp sesini `audio/` açar ve sahip yaklaştıkça yükseltir; çerçeve onunla atar.
func test_the_frame_beats_with_the_heart() -> void:
	_spot(&"chest", 4)
	EventBus.hide_entered.emit(4, Net.my_id())
	await _settle()
	equal("kalp sesi yok, çerçeve atıyor", peek._pulse(), 0.0)
	var sounds := Node.new()
	sounds.add_to_group(Sfx.GROUP)
	add_child(sounds)
	var heart := Heart.new()
	heart.cue = PeekView.HEART
	sounds.add_child(heart)
	heart.level = 1.0
	near("sahip dibinde, çerçeve atmıyor", peek._pulse(), 1.0)
	heart.level = 0.5
	check("uzaktayken de sert atıyor", peek._pulse() < 0.3)
	heart.free()
	equal("kalp sustu, çerçeve atıyor", peek._pulse(), 0.0)

## Ev sahibinin feneri aralığın kenarını aydınlatır; arada duvar varken veya arkadayken aydınlatmaz.
func test_the_lantern_lights_the_frame() -> void:
	var eye := Camera3D.new()
	add_child(eye)
	eye.make_current()
	_spot(&"chest", 4)
	EventBus.hide_entered.emit(4, Net.my_id())
	var lamp := OmniLight3D.new()
	add_child(lamp)
	var lantern := OwnerLantern.new()
	lantern.light = lamp
	lamp.add_child(lantern)
	lamp.position = Vector3(0.5, 0, -2)
	await _settle()
	var near_glow := peek._lamp.y
	check("yakındaki fener ışımıyor", near_glow > 0.5)
	check("ışık fenerin olduğu yanda değil", peek._lamp.x > 0.05)
	lamp.position = Vector3(0, 0, -5)
	await _settle()
	check("uzaktaki fener de yakındaki kadar ışıyor", peek._lamp.y < near_glow * 0.6 and peek._lamp.y > 0.0)
	lamp.position = Vector3(0, 0, 2)
	await _settle()
	near("arkadaki fener", peek._lamp.y, 0.0)
	lamp.position = Vector3(0, 0, -2)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	wall.add_child(shape)
	add_child(wall)
	wall.position = Vector3(0, 0, -1)
	await _settle()
	near("duvarın ardındaki fener", peek._lamp.y, 0.0)
	eye.free()

func test_new_phase_opens_the_view() -> void:
	_spot(&"bed", 1)
	EventBus.hide_entered.emit(1, Net.my_id())
	await _settle()
	EventBus.phase_changed.emit(EventBus.Phase.RESULTS, 1)
	await _settle()
	check("gün bitti, ekranda yatak kaldı", not peek.visible)
	check("arayüzün önüne geçiyor", peek.layer < 0)

## Ayın gölge haritasından yalnız ayın göremediği parçalar çıkar: avludakiler ve ay huzmesinin değdikleri kalır.
func test_moon_skips_only_what_it_cannot_reach() -> void:
	for day in range(1, Castles.count() + 1):
		var castle: Level = (load(CastleList.scene_for_day(day)) as PackedScene).instantiate()
		castle.day = day
		add_child(castle)
		var air := CastleAir.new()
		add_child(air)
		check("%d. şatoda ay her şeyi yeniden çiziyor" % day, MoonShelter.apply(castle, air.moon) > 60)
		check("ay kapalı yerdekileri de sayıyor", air.moon.shadow_caster_mask & MoonShelter.LAYER == 0)
		var beams := MoonShafts.beams(castle.layout, -air.moon.global_basis.z)
		for group in MoonShelter.STATIC:
			for mesh: MeshInstance3D in castle.get_node(group).find_children("*", "MeshInstance3D", true, false):
				if mesh.layers != MoonShelter.LAYER:
					continue
				var box := mesh.global_transform * mesh.get_aabb()
				var id := castle.layout.room_at(box.get_center())
				check("%d. şatoda avludaki %s gölgesiz" % [day, mesh.get_path()], id.is_empty() or not castle.layout.room_by_id(id).open_sky)
				for beam in beams:
					var near := beam.affine_inverse() * box.get_center()
					check("%d. şatoda ay vuran %s gölgesiz" % [day, mesh.get_path()], not AABB(-Vector3.ONE * 0.5, Vector3.ONE).has_point(near))
		castle.free()
		air.free()
