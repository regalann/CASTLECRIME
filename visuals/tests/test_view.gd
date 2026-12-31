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
	near("gece ışığı", air.environment.ambient_light_energy, atmosphere.theme.ambient_energy * CastleAir.FORM.x)
	near("yönlü pay", air.form.light_energy, atmosphere.theme.ambient_energy * CastleAir.FORM.y)
	check("yönlü pay gölge düşürüyor", not air.form.shadow_enabled)
	air.power = 0.0
	near("elektrik kesilince yönlü pay da kısılır", air.form.light_energy, atmosphere.theme.ambient_energy * CastleAir.FORM.y * CastleAir.BLACKOUT_AIR)
	air.power = 1.0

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
		var shelter := MoonShelter.over(castle, air.moon)
		check("ay kapalı yerdekileri de sayıyor", air.moon.shadow_caster_mask & MoonShelter.LAYER == 0)
		var beams := MoonShafts.beams(castle.layout, -air.moon.global_basis.z)
		var skipped := 0
		for group in MoonShelter.SHELL + MoonShelter.INSIDE:
			for mesh: MeshInstance3D in castle.get_node(group).find_children("*", "MeshInstance3D", true, false):
				if mesh.layers != MoonShelter.LAYER:
					continue
				skipped += 1
				var box := mesh.global_transform * mesh.get_aabb()
				var id := castle.layout.room_at(box.get_center())
				check("%d. şatoda avludaki %s gölgesiz" % [day, mesh.get_path()], id.is_empty() or not castle.layout.room_by_id(id).open_sky)
				for beam in beams:
					var near := beam.affine_inverse() * box.get_center()
					check("%d. şatoda ay vuran %s gölgesiz" % [day, mesh.get_path()], not AABB(-Vector3.ONE * 0.5, Vector3.ONE).has_point(near))
		var boards := castle.get_node(MoonShelter.CEILINGS).get_children().map(func(n: Node3D) -> Vector3: return n.position)
		var bare := 0
		for piece: Node3D in castle.get_node(MoonShelter.FLOORS).get_children():
			var mesh: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
			if mesh.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_ON:
				continue
			bare += 1
			var under := piece.position + Vector3.DOWN * (LevelLayout.STOREY - LevelLayout.CEILING)
			check("%d. şatoda %s ışığı alttaki odaya geçiriyor" % [day, piece.name], castle.layout.room_at(piece.position + Vector3.DOWN * LevelLayout.STOREY).is_empty()
					or boards.any(func(at: Vector3) -> bool: return at.distance_to(under) < 0.05))
		check("%d. şatoda döşemeler gölgeye çiziliyor (%d çıktı)" % [day, bare], bare > 60)
		check("%d. şatoda ay her şeyi yeniden çiziyor (%d parça çıktı)" % [day, skipped], skipped > 150)
		var hidden := castle.markers(LevelMarker.Kind.HIDE).filter(func(m: LevelMarker) -> bool:
			return not castle.layout.room_by_id(m.room).open_sky and m.model.find_children("*", "MeshInstance3D", true, false).all(
					func(mesh: MeshInstance3D) -> bool: return mesh.layers == MoonShelter.LAYER))
		check("%d. şatoda saklanma yerleri ayın gölgesinde (%d çıktı)" % [day, hidden.size()], hidden.size() > 4)
		shelter.free()
		castle.free()
		air.free()

## İçeride duran eşya ayın gölgesine girmez; biri onu alıp avluya çıkarınca gölgesi yine düşer.
func test_moon_counts_what_is_carried_out() -> void:
	var castle: Level = (load(CastleList.scene_for_day(1)) as PackedScene).instantiate()
	castle.day = 1
	add_child(castle)
	var air := CastleAir.new()
	add_child(air)
	var shelter := MoonShelter.over(castle, air.moon)
	add_child(shelter)
	var layout := castle.layout
	var inside := castle.markers(LevelMarker.Kind.LOOT).filter(func(m: LevelMarker) -> bool:
		return not shelter.is_lit(AABB(m.position - Vector3.ONE * 0.1, Vector3.ONE * 0.2), MoonShelter.MARGIN, true))
	check("kapalı yerde ganimet yok", not inside.is_empty())
	var loot := Node3D.new()
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	mesh.mesh.size = Vector3.ONE * 0.2
	loot.add_child(mesh)
	castle.add_child(loot)
	loot.position = inside[0].position
	shelter.watch(loot)
	equal("içerideki eşya ayın gölgesinde", mesh.layers, MoonShelter.LAYER)
	await get_tree().create_timer(MoonShelter.LOOK * 2.0).timeout
	equal("kıpırdamadan sayıldı", mesh.layers, MoonShelter.LAYER)
	var yard: LevelLayout.Room = layout.rooms.filter(func(r: LevelLayout.Room) -> bool: return r.open_sky)[0]
	loot.position = Vector3(yard.rect.get_center().x, 1.0, yard.rect.get_center().y)
	await get_tree().create_timer(MoonShelter.LOOK * 2.0).timeout
	equal("avluya çıkan eşyanın gölgesi yok", mesh.layers, 1)
	var other := loot.duplicate() as Node3D
	castle.add_child(other)
	shelter.watch(other)
	equal("avludaki eşya gölgesiz", (other.get_child(0) as MeshInstance3D).layers, 1)
	# Oda dağılırken eşya önce ağaçtan çıkar, sonra silinir; ikisi de bekçiyi düşürmez.
	castle.remove_child(other)
	shelter._process(MoonShelter.LOOK)
	castle.add_child(other)
	shelter.watch(other)
	other.free()
	await get_tree().create_timer(MoonShelter.LOOK * 2.0).timeout
	shelter.free()
	castle.free()
	air.free()

## Alt kattan yukarı, üst kattan aşağı sızan ışığı tek başına tavan tahtası keser.
func test_ceiling_boards_stop_light_both_ways() -> void:
	var board: Node3D = (load("res://assets/structure/ceiling_wood_large.glb") as PackedScene).instantiate()
	add_child(board)
	var solid := (board.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.generate_triangle_mesh()
	var half := LevelLayout.CELL * 0.5 - 0.02
	for x in 9:
		for z in 9:
			var at := Vector3(lerpf(-half, half, x / 8.0), 1.0, lerpf(-half, half, z / 8.0))
			check("tavan tahtası %s noktasında delik" % at, not solid.intersect_ray(at, Vector3.DOWN).is_empty() and not solid.intersect_ray(at * Vector3(1, -1, 1), Vector3.UP).is_empty())
	board.free()
