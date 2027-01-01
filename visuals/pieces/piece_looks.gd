class_name PieceLooks
## Aynı parçadan yan yana birkaç tane durunca birbirinin aynısı görünmesin: kitaplığın, tezgâhın, zırhın ve çitin ölçüsü aynı,
## ayrıntısı farklı eşleri vardır. Seviye planı hep ilkini koyar; burada yalnızca görüntüsü değişir, çarpışması ve rafları
## yerinde kalır. Seçim konuma bağlıdır, bütün oyuncular aynı eşi görür. Avlunun ağacı, çiti ve kuyusu şatoya göredir
## (`plant`).

const LOOKS: Dictionary[StringName, Array] = {
	&"furniture/bookcase_tall": [&"furniture/bookcase_tall", &"furniture/bookcase_tall_b", &"furniture/bookcase_tall_c"],
	&"furniture/kitchen_counter": [&"furniture/kitchen_counter", &"furniture/kitchen_counter_b"],
	&"furniture/armor_stand": [&"furniture/armor_stand", &"furniture/armor_stand_b"],
	&"decor/fence": [&"decor/fence", &"decor/fence_b", &"decor/fence_c"],
}
const TREE := &"structure/tree"
const HEDGE := &"structure/hedge"
const WELL := &"structure/well"
const HEDGE_LONG := 2.0   # m
const MODELS := "res://assets/"

static func vary(castle: Node3D) -> void:
	_share_out(castle, LOOKS)

## Ağacın, çitin ve kuyunun yerine şatonun kendininkini koyar. Kedi, balık, saat ve lolipop ağacı yassıdır: önleri bahçenin
## ortasına döner. Boyanmadan önce çağrılır, malzemeleri eşten eşe başkadır.
static func plant(castle: Node3D, theme: CastleTheme) -> void:
	var folder := func(model: StringName) -> StringName: return StringName("structure/" + model)
	_share_out(castle, { TREE: theme.trees.map(folder), WELL: [folder.call(theme.well)] })
	_line_up(castle, theme.hedges.map(folder))
	if castle is not Level:
		return
	var layout := (castle as Level).layout
	for piece: Node3D in castle.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return name_of(node) == TREE):
		var room := layout.room_by_id(layout.room_at(piece.global_position + Vector3.UP))
		if room:
			var way := room.rect.get_center() - Vector2(piece.global_position.x, piece.global_position.z)
			_body(piece).rotation.y = atan2(way.x, way.y) - piece.global_rotation.y

## Çitler arka arkaya dizilir: sıranın başına ilk eş, arkasına sonuncusu gelir (lokomotif ile vagonlar). Yan yana ikisi aynı
## durmasın diye her ikincisi ters döner.
static func _line_up(castle: Node3D, looks: Array) -> void:
	var stands := castle.find_children("*", "Node3D", true, false).filter(func(node: Node) -> bool: return name_of(node) == HEDGE)
	for piece: Node3D in stands:
		var ahead := 0
		while stands.any(func(other: Node3D) -> bool: return other.global_position.distance_to(piece.to_global(Vector3((ahead + 1) * HEDGE_LONG, 0, 0))) < 0.3):
			ahead += 1
		_wear(piece, looks[-1 if ahead else 0])
		_body(piece).rotation.y = PI * (ahead % 2)

static func _share_out(castle: Node3D, every: Dictionary[StringName, Array]) -> void:
	var stands: Dictionary[StringName, Array] = {}
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := name_of(piece)
		if model in every:
			stands.get_or_add(model, []).append(piece)
	for model in stands:
		var at := PackedVector3Array()
		for piece: Node3D in stands[model]:
			at.append(piece.global_position)
		var looks := share(at, every[model].size())
		for i in at.size():
			if every[model][looks[i]] != model:
				_wear(stands[model][i] as Node3D, every[model][looks[i]])

## Modelin seviye planındaki adı, örneğin furniture/bookcase_tall.
static func name_of(piece: Node) -> StringName:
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
