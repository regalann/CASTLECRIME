class_name PieceLooks
## Aynı mobilyadan yan yana birkaç tane durunca birbirinin aynısı görünmesin: kitaplığın, tezgâhın ve zırhın ölçüsü
## aynı, ayrıntısı farklı eşleri vardır. Seviye planı hep ilkini koyar; burada yalnızca görüntüsü değişir, çarpışması
## ve rafları yerinde kalır. Seçim konuma bağlıdır, bütün oyuncular aynı eşi görür.

const LOOKS: Dictionary[StringName, Array] = {
	&"bookcase_tall": [&"bookcase_tall", &"bookcase_tall_b", &"bookcase_tall_c"],
	&"kitchen_counter": [&"kitchen_counter", &"kitchen_counter_b"],
	&"armor_stand": [&"armor_stand", &"armor_stand_b"],
}
const FOLDER := "res://assets/furniture/%s.glb"

static func vary(castle: Node3D) -> void:
	var stands: Dictionary[StringName, Array] = {}
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := StringName(piece.scene_file_path.get_file().get_basename())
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
	var twin := (load(FOLDER % look) as PackedScene).instantiate()
	_body(piece).mesh = _body(twin).mesh
	twin.free()

static func _body(model: Node) -> MeshInstance3D:
	return model.find_children("*", "MeshInstance3D", true, false)[0]
