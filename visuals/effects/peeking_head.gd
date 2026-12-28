class_name PeekingHead
extends Node3D
## Sandıkta veya perdenin ardında saklanan arkadaşın dışarıdan görünen başı: kapağın aralığından gözleri görünür,
## perdenin arasından uzanıp bakınır. Nefesini tutunca eğilir ya da içeri çekilir. Saklanma yerine eklenir, yeri başın
## göz hizasındaki ortasıdır. Dolaptakinin kendi gövdesi görünür, ona baş konmaz.

const PLACES: Array[StringName] = [&"chest", &"curtain"]
const EYES := 0.25            # m, boyundan gözlere
const RIM := 0.74             # m, sandığın ağzı
## Sandıkta gözlerin yüksekliği (m).
const DUCKED := 0.40
const AT_GAP := 0.725
const FOUND := 0.68
const NECK := 0.63            # m, kapağı aralayanın boynu; başı küçük de olsa çenesi ağızdan aşağıda kalır
const IN_CHEST := Vector2(0.30, 0.09)   # m, x ve z; kilidin yanında, ön tahtanın hemen ardında
## Kapağın içi: yatayken başın üstündeki yüksekliği (m) ve açıldıkça yükselmesi (m/radyan). Şapka buraya sığar.
const ROOF := Vector2(0.93, 0.47)
## Perdenin önü ve arkası (m).
const OUT := 0.17
const IN := -0.26
const GONE := -0.12           # m, bundan geride tamamen kumaşın ardındadır
const SHY := Vector2(6.0, 7.5)   # m, uyanık sahip bu kadar yaklaşınca perdeden çekilir, bu kadar uzaklaşınca bakar
const WARY := 14.0            # m, uyanık sahibi gözüyle izler
const CURIOUS := 6.0          # m, yanına gelen arkadaşına bakar
const TURN := Vector2(0.35, 0.8)   # radyan, başın en çok eğilmesi ve dönmesi
const NARROW := 0.08          # radyan, kapağın aralığında eğilebildiği
const TURN_RATE := 9.0        # /sn
const GLANCE := Vector2(0.7, 2.2)  # sn, kimse yokken iki bakınma arası
const BLINK := Vector2(1.6, 4.5)   # sn
const SHUT := 0.13            # sn, göz kırpma
const SHIVER := 0.006         # m
const CHATTER := 13.0         # radyan/sn, konuşurken ağzının açılıp kapanması
const FAR := 26.0             # m, bundan uzakta çizilmez

## HideSpot'un durum bitleri.
var state := 0
var spot_id := 0
var talking := false

var _tag: StringName
var _spot: Node3D
var _lid: Node3D
var _who: Node3D
var _eye_line := 0.0          # m, perdede gözlerin yüksekliği
var _neck := Node3D.new()
var _voice := Node3D.new()    # konuşma çizgilerinin yeri; sandıkta tahtalara girmesin diye küçük ve yüksektedir
var _hat: Node3D
var _hat_top := 0.0           # m, şapkanın baştan yukarıda kalan boyu
var _face: FaceParts
var _way := Spring.new(3.0, 0.5)
var _afraid := false          # uyanık sahip dibinde
var _glance := Vector2.ZERO
var _next_glance := 0.0
var _next_blink := 1.0
var _clock := 0.0

static var _mesh: ArrayMesh

## `spot` saklanma yeri, `who` içindeki, `thief` onun görüntüsü.
static func put(spot: Node3D, who: Node3D, thief: ThiefView) -> PeekingHead:
	var head := PeekingHead.new()
	head._spot = spot
	head._tag = spot.get(&"tag")
	head.spot_id = spot.get(&"id")
	head._who = who
	head._lid = spot.find_child("chest_lid", true, false)
	head._dress(thief)
	spot.add_child(head)
	return head

func _dress(thief: ThiefView) -> void:
	var tall: float = _who.get(&"height")
	var size := BodyStretch.head_height(tall) / BodyStretch.HEAD
	_eye_line = minf(tall - BodyTuning.EYE_BELOW_TOP, (HideSpot.STYLES[&"curtain"].eye as Vector3).y)
	scale = Vector3.ONE * size
	_neck.position.y = -EYES
	add_child(_neck)
	if _tag == &"chest":
		_voice.scale = Vector3.ONE * 0.7
		_voice.position.y = 0.14
	_neck.add_child(_voice)
	var skin := MeshInstance3D.new()
	skin.mesh = head_mesh()
	_neck.add_child(skin)
	# Göz kapaklarını ve ağzı animation/ çizer; tek kemikli bir iskelet onlara yeter.
	var bone := Skeleton3D.new()
	bone.add_bone("Head")
	_neck.add_child(bone)
	_face = FaceParts.attach(bone, Vector3(0.075, EYES, 0.162), Vector3(0.062, 0.072, 0.052), Color("c98a63"),
			Vector3(0.01, 0.072, 0.166), Vector3(0.055, 0.045, 0.012))
	if thief.hat != "":
		_hat = (load("res://assets/characters/%s.glb" % thief.hat) as PackedScene).instantiate()
		_hat.position.y = BodyStretch.HEAD
		_neck.add_child(_hat)
		_hat_top = ItemCatalog.bounds(_hat).end.y
	for part: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		part.visibility_range_end = FAR
	_way.reset(_hidden())
	_move(0.0)

## İçeri ilk girdiği ve nefesini tuttuğu yer; dışarıdan görünmez.
func _hidden() -> Vector3:
	return Vector3(IN_CHEST.x, DUCKED, IN_CHEST.y) if _tag == &"chest" else Vector3(0.0, _eye_line, IN)

func _goal() -> Vector3:
	var at := _hidden()
	if _tag != &"chest":
		at.z = IN if _afraid or state & HideSpot.HOLDING else OUT
	elif state & HideSpot.OPENED:
		at.y = FOUND
	elif not state & (HideSpot.HOLDING | HideSpot.HANDLE):
		at.y = NECK + EYES * scale.y if state & HideSpot.AJAR else AT_GAP
	return at

## Başı dışarıda mı? Aralıktan yalnızca gözleri görünüyorsa değildir.
func is_out() -> bool:
	return position.z > 0.0 if _tag != &"chest" else position.y > RIM

func _process(delta: float) -> void:
	_clock += delta
	var watched := _watch()
	_look(watched, delta)
	_move(delta)
	_next_blink -= delta
	if _next_blink < -SHUT:
		_next_blink = randf_range(BLINK.x, BLINK.y)
	_face.express(1.0 if _next_blink < 0.0 else 0.0, absf(sin(_clock * CHATTER)) if talking else 0.0)
	VoiceLines.of(_voice, _who).talking = talking and is_out()

func _move(delta: float) -> void:
	position = _way.update(delta, _goal()) if delta > 0.0 else _way.value
	if _afraid:
		position.x += sin(_clock * 57.0) * SHIVER
	visible = _tag == &"chest" or position.z > GONE
	if _hat and _tag == &"chest" and _hat_top > 0.0:
		# Şapkası kapağın altında ezilir; eğilenin şapkası da ağızdan taşmaz.
		var top := RIM - 0.04 if state & HideSpot.HOLDING else ROOF.x + ROOF.y * absf(_lid.rotation.x if _lid else 0.0)
		var room := top - position.y - (BodyStretch.HEAD - EYES) * scale.y
		_hat.scale.y = clampf(room / (_hat_top * scale.y), 0.12, 1.0)

## Baktığı nokta, dünyada: önce uyanık sahip, sonra yanına gelen arkadaşı. Kimse yoksa INF.
func _watch() -> Vector3:
	for lord: Node3D in get_tree().get_nodes_in_group(&"castle_owner"):
		var far := lord.global_position.distance_to(_spot.global_position)
		var awake: bool = lord.get(&"state") != EventBus.OwnerState.SLEEPING
		_afraid = awake and far < (SHY.y if _afraid else SHY.x)
		if awake and far < WARY:
			return lord.global_position + Vector3.UP * CreatureTuning.OWNER_EYE
	var nearest := CURIOUS
	var point := Vector3.INF
	for friend: Node3D in get_tree().get_nodes_in_group(&"players"):
		var far := friend.global_position.distance_to(_spot.global_position)
		if friend != _who and friend.visible and far < nearest:
			nearest = far
			point = friend.global_position + Vector3.UP * (friend.get(&"height") as float) * 0.9
	return point

func _look(point: Vector3, delta: float) -> void:
	if point == Vector3.INF:
		_next_glance -= delta
		if _next_glance <= 0.0:
			_next_glance = randf_range(GLANCE.x, GLANCE.y)
			_glance = Vector2(randf_range(-0.12, 0.15), randf_range(-0.7, 0.7))
	else:
		var to := _spot.global_transform.affine_inverse() * point - position
		_glance = Vector2(-atan2(to.y, Vector2(to.x, to.z).length()), atan2(to.x, to.z))
	var turn := 1.0 - exp(-TURN_RATE * delta)
	var nod := NARROW if _tag == &"chest" and not state & (HideSpot.AJAR | HideSpot.OPENED) else TURN.x
	rotation.x = lerp_angle(rotation.x, clampf(_glance.x, -nod, nod), turn)
	rotation.y = lerp_angle(rotation.y, clampf(_glance.y, -TURN.y, TURN.y), turn)

## Hırsız modelinin yalnızca başı, boynunun üstünden. Bütün başlarda ortaktır.
static func head_mesh() -> ArrayMesh:
	if _mesh:
		return _mesh
	var model := ThiefView.MODEL.instantiate()
	var bones: Skeleton3D = model.find_children("*", "Skeleton3D")[0]
	var body: MeshInstance3D = bones.get_node(^"Body")
	var neck := bones.get_bone_global_rest(bones.find_bone(&"Head")).origin
	var bind := -1
	for i in body.skin.get_bind_count():
		if body.skin.get_bind_name(i) == &"Head":
			bind = i
	_mesh = ArrayMesh.new()
	for surface in body.mesh.get_surface_count():
		var arrays := body.mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var owners: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var per := owners.size() / points.size()
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kept := 0
		for t in range(0, corners.size(), 3):
			var whole := true
			for k in 3:
				var share := 0.0
				for w in range(corners[t + k] * per, corners[t + k] * per + per):
					share += weights[w] if owners[w] == bind else 0.0
				whole = whole and share > 0.5
			if not whole:
				continue
			kept += 1
			for k in 3:
				tool.set_normal(normals[corners[t + k]])
				tool.set_uv(uvs[corners[t + k]])
				tool.add_vertex(points[corners[t + k]] - neck)
		if kept:
			tool.commit(_mesh)
			_mesh.surface_set_material(_mesh.get_surface_count() - 1, body.mesh.surface_get_material(surface))
	model.free()
	return _mesh
