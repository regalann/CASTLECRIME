@tool
extends EditorScenePostImport
## Model içeri alınırken far.mjs'in dosyaya eklediği uzaktan görünen sade hâlleri modele takar (.glb.import, import_script).
## Köşeler dosyadan okunur: içeri alan Godot onların sırasını değiştirir, basamaklar ise dosyadaki sırayı gösterir.
## Ortak boyanın renk şeritlerinden boyanan modelin boyası da burada keskin okunur (`_sharpen`).

const JSON_AT := 20            # bayt, glb başlığından sonrası
const HEAD := 8                # bayt, her bölümün başlığı
const TRIANGLES := Mesh.PRIMITIVE_TRIANGLES
const LONGEST := 127.0         # yönlerin yazıldığı ölçü
const SHEET := "treasure"
const PICTURES := 0.374        # treasure.png'de tabloların, kürenin, saat yüzünün bittiği yer; altı renk şeritleridir

var _doc: Dictionary
var _blob: PackedByteArray

func _post_import(scene: Node) -> Object:
	_open(get_source_file())
	_sharpen(scene)
	var parts := scene.find_children("*", "MeshInstance3D", true, false)
	for mesh: Dictionary in _doc.meshes:
		var surfaces: Array = mesh.primitives
		if not surfaces.any(func(one: Dictionary) -> bool: return not _far(one).is_empty()):
			continue
		var name_ := ("%s_%s" % [get_source_file().get_file().get_basename(), mesh.name]).validate_node_name()
		var own := parts.filter(func(part: MeshInstance3D) -> bool: return part.mesh.resource_name == name_)
		if own.is_empty():
			push_error("%s: %s bulunamadı, uzak basamakları takılmadı" % [get_source_file(), name_])
			continue
		var new := _with_steps(own[0].mesh as ArrayMesh, surfaces)
		for part: MeshInstance3D in own:   # dört tekerlek aynı modeli paylaşır
			part.mesh = new
	return scene

## Şeridin küçültülmüşünde komşu renkler birbirine karışır: uzaktaki ya da yandan görünen incecik altın griye, kırmızı pembeye
## dönerdi. Şeridin içi dümdüz geçiştir, küçültülmüşü gerekmez. Resimli modelinki kalır: uzaktaki tablo karıncalanmasın.
func _sharpen(scene: Node) -> void:
	var paint: BaseMaterial3D
	for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var own := part.mesh.surface_get_material(i) as BaseMaterial3D
			if own == null or own.resource_name != SHEET:
				continue
			paint = own
			for at: Vector2 in part.mesh.surface_get_arrays(i)[Mesh.ARRAY_TEX_UV]:
				if at.y < PICTURES:
					return
	if paint:
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR

func _open(path: String) -> void:
	var raw := FileAccess.get_file_as_bytes(path)
	var size := raw.decode_u32(12)
	_doc = JSON.parse_string(raw.slice(JSON_AT, JSON_AT + size).get_string_from_utf8())
	_blob = raw.slice(JSON_AT + size + HEAD)

static func _far(surface: Dictionary) -> Dictionary:
	return surface.get("extras", {}).get("far", {})

## Aynı model, dosyadaki basamaklarıyla. Gölge ve derinlik geçişi için köşeleri yalnız yerine göre birleşmiş bir eşi daha olur.
func _with_steps(old: ArrayMesh, surfaces: Array) -> ArrayMesh:
	var out := ArrayMesh.new()
	var shade := ArrayMesh.new()
	out.resource_name = old.resource_name
	for i in surfaces.size():
		var prim: Dictionary = surfaces[i]
		var packed := old.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _bytes(prim.attributes.POSITION).to_vector3_array()
		arrays[Mesh.ARRAY_NORMAL] = _bytes(prim.attributes.NORMAL).to_vector3_array()
		arrays[Mesh.ARRAY_TEX_UV] = _bytes(prim.attributes.TEXCOORD_0).to_vector2_array()
		if prim.attributes.has("TEXCOORD_1"):   # duvar taşlarının gözü (masonry.py)
			arrays[Mesh.ARRAY_TEX_UV2] = _bytes(prim.attributes.TEXCOORD_1).to_vector2_array()
		arrays[Mesh.ARRAY_INDEX] = _triangles(prim.indices)
		var steps := _steps(arrays, _far(prim))
		out.add_surface_from_arrays(TRIANGLES, arrays, [], steps, packed)
		out.surface_set_name(i, old.surface_get_name(i))
		out.surface_set_material(i, old.surface_get_material(i))
		_add_shade(shade, arrays, steps, packed)
	out.shadow_mesh = shade
	return out

## Basamakların üçgenleri, ekran noktasının boyuna göre; eklenen köşeler `arrays`e yazılır. Sıkıştırılmış düzen: far.mjs, `packed`.
func _steps(arrays: Array, far: Dictionary) -> Dictionary:
	var steps: Dictionary = {}
	if far.is_empty():
		return steps
	var raw := _view(far.view).decompress(int(far.size), FileAccess.COMPRESSION_DEFLATE)
	var more := int(far.more)
	var numbers := (raw.size() - more * 3) / 2
	var at := 0
	var last := 0
	for i in more:
		last += raw[i] | raw[numbers + i] << 8
		arrays[Mesh.ARRAY_VERTEX].append(arrays[Mesh.ARRAY_VERTEX][last])
		for art: int in [Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]:
			if arrays[art]:
				arrays[art].append(arrays[art][last])
		var turn := Vector3(raw.decode_s8(numbers * 2 + i), raw.decode_s8(numbers * 2 + more + i), raw.decode_s8(numbers * 2 + more * 2 + i))
		arrays[Mesh.ARRAY_NORMAL].append((turn / LONGEST).normalized())
	at = more
	for step: Array in far.steps:
		var index := PackedInt32Array()
		index.resize(int(step[1]) * 3)
		last = 0
		for t in range(0, index.size(), 3):
			var gap := raw[at] | raw[numbers + at] << 8
			last += (gap >> 1) ^ -(gap & 1)
			index[t] = last   # ön yüz Godot'da tersine döner: ikinci ve üçüncü yer değiştirir
			index[t + 2] = last + (raw[at + 1] | raw[numbers + at + 1] << 8)
			index[t + 1] = last + (raw[at + 2] | raw[numbers + at + 2] << 8)
			at += 3
		steps[float(step[0])] = index
	return steps

func _add_shade(shade: ArrayMesh, arrays: Array, steps: Dictionary, packed: int) -> void:
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var place: Dictionary[Vector3, int] = {}
	var own := PackedInt32Array()
	own.resize(points.size())
	for i in points.size():
		own[i] = place.get_or_add(points[i], place.size())
	var less := []
	less.resize(Mesh.ARRAY_MAX)
	less[Mesh.ARRAY_VERTEX] = PackedVector3Array(place.keys())
	less[Mesh.ARRAY_INDEX] = _renumbered(arrays[Mesh.ARRAY_INDEX], own)
	var far: Dictionary = {}
	for error: float in steps:
		far[error] = _renumbered(steps[error], own)
	shade.add_surface_from_arrays(TRIANGLES, less, [], far, packed)

static func _renumbered(index: PackedInt32Array, own: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(index.size())
	for i in index.size():
		out[i] = own[index[i]]
	return out

func _view(index: float) -> PackedByteArray:
	var view: Dictionary = _doc.bufferViews[int(index)]
	var start := int(view.get("byteOffset", 0))
	return _blob.slice(start, start + int(view.byteLength))

func _bytes(index: float) -> PackedByteArray:
	var acc: Dictionary = _doc.accessors[int(index)]
	var width: int = { "SCALAR": 1, "VEC2": 2, "VEC3": 3 }[acc.type] * { 5123: 2, 5125: 4, 5126: 4 }[int(acc.componentType)]
	var start := int(acc.get("byteOffset", 0))
	return _view(acc.bufferView).slice(start, start + int(acc.count) * width)

## Üçgen köşeleri; glTF'in ön yüzü Godot'nunkinin tersine döner.
func _triangles(index: float) -> PackedInt32Array:
	var raw := _bytes(index)
	var out := PackedInt32Array()
	if int(_doc.accessors[int(index)].componentType) == 5125:
		out = raw.to_int32_array()
	else:
		out.resize(raw.size() / 2)
		for i in out.size():
			out[i] = raw.decode_u16(i * 2)
	for i in range(0, out.size(), 3):
		var second := out[i + 1]
		out[i + 1] = out[i + 2]
		out[i + 2] = second
	return out
