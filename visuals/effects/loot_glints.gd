class_name LootGlints
extends MultiMeshInstance3D
## Çalınacak eşyaların üstünde ara ara çakan yıldızlar. Eşya gövdelerini `loot_items` grubundan bulur;
## gizlenen veya ağaçtan çıkan eşyada susar. Hepsi tek seferde çizilir.

const GROUP := &"loot_items"
const FLASH := 0.7               # sn
const PAUSE := Vector2(1.6, 4.5) # sn, iki çakma arası
const RANGE := 22.0              # m, bundan uzaktaki eşya çakmaz
const SIZE := 0.34               # m
const MAX := 96
## Göz hizasından bu kadar yukarıdaki eşya, aşağıdan fark edilsin diye sürekli hale taşır.
const HIGH_ABOVE := 2.0          # m
const HALO_FADE := 1.0           # m, halenin belirdiği yükseklik aralığı

class Spark:
	var item: Node3D
	var age := 1.0
	var wait := 0.0
	var offset := Vector3.ZERO
	var phase := randf()

var _sparks: Dictionary[Node3D, Spark] = {}
var _tops: Dictionary[Node3D, float] = {}

func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	var paint := ShaderMaterial.new()
	paint.shader = preload("glint.gdshader")
	quad.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = MAX
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	top_level = true
	# Eşyalar bütün şatoya yayılır; tek kutu hepsini kapsar.
	custom_aabb = AABB(Vector3(-200, -20, -200), Vector3(400, 60, 400))

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var shown := 0
	for item: Node3D in get_tree().get_nodes_in_group(GROUP):
		if not item.is_visible_in_tree() or item.global_position.distance_to(camera.global_position) > RANGE:
			continue
		var spark := _spark_for(item)
		var halo := halo_strength(item.global_position.y + _tops[item] * 0.5 - camera.global_position.y)
		if halo > 0.0 and shown < MAX:
			multimesh.set_instance_transform(shown, Transform3D(Basis.IDENTITY, item.global_position + Vector3.UP * _tops[item] * 0.5))
			multimesh.set_instance_custom_data(shown, Color(spark.phase, halo, 0, 0))
			shown += 1
		if spark.wait > 0.0:
			spark.wait -= delta
			continue
		if spark.age >= 1.0:
			spark.age = 0.0
			spark.offset = Vector3(randf_range(-0.1, 0.1), _tops[item] * randf_range(0.6, 1.0), randf_range(-0.1, 0.1))
		spark.age = minf(spark.age + delta / FLASH, 1.0)
		if spark.age >= 1.0:
			spark.wait = randf_range(PAUSE.x, PAUSE.y)
		elif shown < MAX:
			multimesh.set_instance_transform(shown, Transform3D(Basis.IDENTITY, item.global_position + spark.offset))
			multimesh.set_instance_custom_data(shown, Color(spark.age, 0, 0, 0))
			shown += 1
	multimesh.visible_instance_count = shown

func _spark_for(item: Node3D) -> Spark:
	if not _sparks.has(item):
		var spark := Spark.new()
		spark.item = item
		spark.wait = randf_range(0.0, PAUSE.y)
		_sparks[item] = spark
		_tops[item] = _top_of(item)
		item.tree_exited.connect(func() -> void:
			_sparks.erase(item)
			_tops.erase(item), CONNECT_ONE_SHOT)
	return _sparks[item]

## 0 hale yok, 1 tam. `above`: eşyanın gözden ne kadar yukarıda olduğu (m).
static func halo_strength(above: float) -> float:
	return clampf((above - HIGH_ABOVE) / HALO_FADE, 0.0, 1.0)

## Modelin görünen tepesi, gövdenin başlangıç noktasına göre.
static func _top_of(item: Node3D) -> float:
	var top := 0.1
	for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (item.global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()).end.y)
	return top
