class_name PieceLooks
## Aynı parçadan yan yana birkaç tane durunca birbirinin aynısı görünmesin: kitaplığın, tezgâhın, zırhın, ağacın ve çitin
## ölçüsü aynı, ayrıntısı farklı eşleri vardır. Seviye planı hep ilkini koyar; burada yalnızca görüntüsü değişir, çarpışması
## ve rafları yerinde kalır. Seçim konuma bağlıdır, bütün oyuncular aynı eşi görür.

const LOOKS: Dictionary[StringName, Array] = {
	&"furniture/bookcase_tall": [&"furniture/bookcase_tall", &"furniture/bookcase_tall_b", &"furniture/bookcase_tall_c"],
	&"furniture/kitchen_counter": [&"furniture/kitchen_counter", &"furniture/kitchen_counter_b"],
	&"furniture/armor_stand": [&"furniture/armor_stand", &"furniture/armor_stand_b"],
	&"structure/tree": [&"structure/tree", &"structure/tree_b"],
	&"decor/fence": [&"decor/fence", &"decor/fence_b", &"decor/fence_c"],
}
const MODELS := "res://assets/"

static func vary(castle: Node3D) -> void:
	var stands: Dictionary[StringName, Array] = {}
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := name_of(piece)
		if model in LOOKS:
			stands.get_or_add(model, []).append(piece)
	for model in stands:
		var at := PackedVector3Array()
		for piece: Node3D in stands[model]:
			at.append(piece.global_position)
		var looks := share(at, LOOKS[model].size())
		for i in at.size():
			if looks[i] > 0:
				_wear(stands[model][i] as Node3D, LOOKS[model][looks[i]])

## Modelin seviye planındaki adı, örneğin furniture/bookcase_tall.
static func name_of(piece: Node3D) -> StringName:
	return StringName(piece.scene_file_path.trim_prefix(MODELS).get_basename())

## Her yere, aynısı en uzakta kalan eşi verir. İlk eş şatodan şatoya değişir.
static func share(at: PackedVector3Array, count: int) -> PackedInt32Array:
	var looks := PackedInt32Array()
	for i in at.size():
		var start := int(absf(at[0].x) + absf(at[0].z)) % count
		var best := start
		var farthest := -1.0
		for k in count:
			var look := (start + k) % count
			var nearest := INF
			for j in i:
				if looks[j] == look:
					nearest = minf(nearest, at[i].distance_to(at[j]))
			if nearest > farthest:
				farthest = nearest
				best = look
		looks.append(best)
	return looks

static func _wear(piece: Node3D, look: StringName) -> void:
	var twin := (load(MODELS + look + ".glb") as PackedScene).instantiate()
	_body(piece).mesh = _body(twin).mesh
	twin.free()

static func _body(model: Node) -> MeshInstance3D:
	return model.find_children("*", "MeshInstance3D", true, false)[0]
