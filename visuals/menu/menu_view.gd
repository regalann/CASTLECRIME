class_name MenuView
extends StageScreen
## Ana menünün arkasındaki sahne (`NightWatch`). Arayüz menüyü açınca `raise()`, kapatınca `lower()` çağırır. Sahne
## ekran kartında bir kez çizilene kadar `visible` kapalıdır, arayüz o sırada kendi duvarını çizer; oyun sahneyi
## beklemeden açılır, takılırsa duvarın arkasında takılır.

const GROUP := &"menu_view"
const PATIENCE := 3        # kare, menü önce ekrana gelsin
const WARM_UP := 1         # kare, sahnenin bütünü duvarın arkasında çizilir
const HEIGHTS: Array[float] = [1.85, 1.2, 2.4, 0.8, 1.6]

static var _last := 0      # son gösterilen gün; art arda aynı şato gelmez

var _asked := 0            # her açma ve kapamada artar; bekleyen eski istek bununla anlaşılır

func _ready() -> void:
	super()
	layer = -1
	add_to_group(GROUP)
	EventBus.session_started.connect(lower)

func raise() -> void:
	if stage:
		return
	_asked += 1
	if not await _frames_pass(PATIENCE):
		return
	show_castle(_next_day())
	hide()
	if await _unfold() and await _frames_pass(WARM_UP):
		get_viewport().disable_3d = true
		show()

## Ekran kartı her malzeme türünü ilk çizişinde hazırlar. Hepsi aynı karede istenirse oyun bir bilgisayarda ilk kez
## açılırken pencere uzun uzun donar; sahne bu yüzden her karede bir yeni türle belirir, takılma karelere bölünür.
func _unfold() -> bool:
	_port.render_target_update_mode = SubViewport.UPDATE_DISABLED   # kurulurken atılan parçalar önce silinsin
	if not await _frames_pass(1):
		return false
	_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var steps: Array[Array] = [[]]
	var seen: Dictionary[String, bool] = {}
	for part: GeometryInstance3D in stage.find_children("*", "GeometryInstance3D", true, false):
		var known := seen.size()
		for look in looks_of(part):
			seen[look] = true
		if seen.size() > known:
			steps.append([])
		steps[-1].append([part, part.layers])
		part.layers = 0   # görünmez ama sahnede: hazırlığı arka planda başlar
	for step in steps:
		for entry: Array in step:
			(entry[0] as GeometryInstance3D).layers = entry[1]
		if not await _frames_pass(1):
			return false
	return true

## Parçanın malzeme türleri. Aynı türden parçalar ekran kartında aynı hazırlığı ister, renkleri ve dokuları başka olsa da.
static func looks_of(part: GeometryInstance3D) -> Array[String]:
	var mesh: Mesh
	if part is MeshInstance3D:
		mesh = (part as MeshInstance3D).mesh
	elif part is MultiMeshInstance3D:
		mesh = (part as MultiMeshInstance3D).multimesh.mesh
	elif part is GPUParticles3D:
		mesh = (part as GPUParticles3D).draw_pass_1
	var looks: Array[String] = []
	for i in mesh.get_surface_count() if mesh else 0:
		var look := part.material_override if part.material_override else mesh.surface_get_material(i)
		if part is MeshInstance3D:
			look = (part as MeshInstance3D).get_active_material(i)
		if look is ShaderMaterial:
			looks.append((look as ShaderMaterial).shader.resource_path)
		elif look is BaseMaterial3D:
			var plain := look as BaseMaterial3D
			looks.append(str([plain.shading_mode, plain.transparency, plain.blend_mode, plain.cull_mode, plain.billboard_mode, plain.emission_enabled, plain.vertex_color_use_as_albedo]))
	return looks

func lower() -> void:
	_asked += 1
	close()

## Bu kadar kare bekler; arada menü kapandıysa false döner.
func _frames_pass(count: int) -> bool:
	var asked := _asked
	for i in count:
		await get_tree().process_frame
		if not is_inside_tree() or asked != _asked:
			return false
	return true

static func _next_day() -> int:
	var day := randi_range(1, Castles.count() - 1)
	_last = day + int(day >= _last and _last > 0)
	return _last

func show_castle(day: int) -> void:
	var crew: Array[FinaleStage.Actor] = []
	for i in HEIGHTS.size():
		crew.append(FinaleStage.Actor.make(i, i, HEIGHTS[i]))
	var watch := NightWatch.new()
	watch.day = day
	open(watch, null, CastleThemes.for_day(day), crew)
