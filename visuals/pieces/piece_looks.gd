class_name PieceLooks
## Aynı parçadan yan yana birkaç tane durunca birbirinin aynısı görünmesin: kitaplığın, tezgâhın, zırhın ve çitin ölçüsü aynı,
## ayrıntısı farklı eşleri vardır. Seviye planı hep ilkini koyar; burada yalnızca görüntüsü değişir, çarpışması ve rafları
## yerinde kalır. Seçim konuma bağlıdır, bütün oyuncular aynı eşi görür. Avlunun ağacı, çiti ve kuyusu (`plant`), duvarın
## meşalesi ve tavanın avizesi (`light`), ganimetin durduğu duvar rafı (`shelve`), mutfağın ocağı ile şömine (`warm`) şatoya göredir.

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
const TORCH := &"props/torch_mounted"
## Avize -> yalnız kancası ve zinciri. Gövdesi ayrı modeldir, zincirin ucuna takılır.
const CHAINS: Dictionary[StringName, StringName] = { &"props/chandelier": &"props/chandelier_chain", &"props/chandelier_long": &"props/chandelier_chain_long" }
const SHORT_CHAIN := &"props/chandelier_chain"
const FLAMES := "flames"             # avizenin mum alevleri; gizlenince avize söner
const FRAME := "Frame"               # zincire takılan gövde
const GRAND := 1.6                   # uzun zincirli avizenin gövdesi: üç kat yüksek salonda öteki kadar küçük kalırdı
const LAMP := -1.45                  # m, avizenin ışığı kısa zincirin kancasından bu kadar aşağıda (CastleLights)
## Duvar rafı -> şatonun rafının adının sonu. Üstleri aynı yerdedir.
const SHELVES: Dictionary[StringName, String] = { &"furniture/shelf_small": "", &"furniture/shelf_large": "_large", &"furniture/shelves": "_large" }
const TIERS := &"furniture/shelves"  # iki katlısı, uzun rafın iki kez asılmışıdır
const TIER: Array[Vector3] = [Vector3(0.0, 0.88, 0.20), Vector3(0.0, 2.08, 0.20)]   # m, katlarının yeri; iki katlının sırtı 20 cm öndedir
const UPPER := "Upper"
const STOVE := &"furniture/kitchen_stove"
const HEARTH := &"furniture/fireplace"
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

## Meşale ile avizenin yerine şatonun kendininkini takar. Alevlerin yeri bütün meşalelerde aynıdır, ışık oynamaz. Üssün ve
## avizesi çizilmemiş şatonunki olduğu gibi kalır.
static func light(root: Node3D, theme: CastleTheme) -> void:
	if theme.door == &"":
		return
	var torch := StringName("props/torch_%s" % theme.door)
	var frame := MODELS + "props/chandelier_%s.glb" % theme.door
	var hung := ResourceLoader.exists(frame)
	var end := LowPoly.model(SHORT_CHAIN).get_aabb().position.y
	for piece: Node3D in root.find_children("*", "Node3D", true, false):
		var model := name_of(piece)
		if model == TORCH:
			_wear(piece, torch)
		elif hung and model in CHAINS:
			_wear(piece, CHAINS[model])
			_hang(piece, load(frame) as PackedScene, end, _body(piece).mesh.get_aabb().position.y - end)

## Duvar raflarının yerine şatonun kendininkini asar: rafı kedi, kaz, ahtapot, ejderha pençesi tutar. Ganimetin durduğu
## yüz bütün raflarda aynı düzlüktedir. Üssünkiler olduğu gibi kalır.
static func shelve(castle: Node3D, theme: CastleTheme) -> void:
	if theme.door == &"":
		return
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := name_of(piece)
		if model not in SHELVES:
			continue
		_wear(piece, StringName("furniture/shelf_%s%s" % [theme.door, SHELVES[model]]))
		if model == TIERS:
			var body := _body(piece)
			var upper := MeshInstance3D.new()
			upper.name = UPPER
			upper.mesh = body.mesh
			upper.position = TIER[1] - TIER[0]
			body.position += TIER[0]
			body.add_child(upper)

## Mutfak ocağı ile şöminenin yerine şatonun kendininkini koyar: ateş kedinin, kurbağanın, ejderhanın ağzında yanar. Üstleri
## aynı yükseklikte ve boştur, şöminenin alevi yerinde kalır. Üssünki ve şöminesi olmayan şatonunki olduğu gibi kalır.
static func warm(castle: Node3D, theme: CastleTheme) -> void:
	if theme.door == &"":
		return
	for piece: Node3D in castle.find_children("*", "Node3D", true, false):
		var model := name_of(piece)
		if model != STOVE and model != HEARTH:
			continue
		var look := StringName("furniture/%s_%s" % ["stove" if model == STOVE else "hearth", theme.door])
		if ResourceLoader.exists(MODELS + look + ".glb"):
			_wear(piece, look)

## Gövdeyi zincirin ucuna (end, kısa zincirde) takar. drop: zincirin kısasından ne kadar aşağıda, m.
static func _hang(chandelier: Node3D, frame: PackedScene, end: float, drop: float) -> void:
	var grown := GRAND if drop < 0.0 else 1.0
	var lift := end * (1.0 - grown)
	var twin := frame.instantiate()
	for part: MeshInstance3D in twin.find_children("*", "MeshInstance3D", true, false):
		var own := chandelier.find_child(FLAMES, true, false) as MeshInstance3D
		if part.name != FLAMES:
			own = MeshInstance3D.new()
			own.name = FRAME
			var paint := CastlePaint.timber(part.mesh.surface_get_material(0) as BaseMaterial3D, preload("../materials/chandelier.gdshader"))
			paint.set_shader_parameter(&"lamp", Vector3.UP * (LAMP - lift) / grown)
			own.material_override = paint
			_body(chandelier).add_child(own)
		own.mesh = part.mesh
		own.position = Vector3.UP * (drop + lift)
		own.scale = Vector3.ONE * grown
	twin.free()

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
