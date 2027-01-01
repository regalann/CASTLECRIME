class_name GameItem
extends LootBody
## Çalınabilen eşya veya yem. Kendi başına karar vermez: durumunu host'ta ItemWorld belirler,
## her makinede apply() ile uygulanır.

enum State {
	RESTING,   ## yerinde duruyor, kimse dokunmadı
	LOOSE,     ## bırakıldı, fiziğe tabi
	HELD,      ## bir oyuncuda; slot InteractTuning.HANDS'ten küçükse cep, eşitse eller
	SECURED,   ## arabada, sayıldı
	PLACED,    ## yem, kabıyla yerde
	EMPTY,     ## yemin kabı boşaldı
	SNATCHED,  ## hayaletin elinde; slot kapan engelin numarası
	USED,      ## örtü olarak asılı
}

## Alınabilecek eşyalar; visuals/ uzaktan seçilsinler diye bunları parlatır.
const GROUP := &"loot_items"
const GROW_TIME := 0.15   # sn, elden çıkınca gerçek boyuna dönmesi

var item_id := 0
var tag: StringName
var state := State.RESTING
var holder := 0
var slot := -1
var value := 0
var first_value := 0
var large := false
var fragile := false
var star := false   # gecenin gözdesi
var size := Vector3.ONE * 0.2
var home := Transform3D.IDENTITY
var marker: LevelMarker   # rafı; kişi sayısı değişince yükselip alçalabilir
## Host'ta: üsten getirilen alet kullanıldı mı?
var spent := false
## Host'ta: havadayken fırlatan ve fırlattığı yer. Durunca veya birine çarpınca unutulur (0).
var thrower := 0
var thrown_from := Vector3.ZERO
## Host'ta: elinden çıkaranın bastığı yer. Kaybolan eşya bir kez oraya, sonra ilk yerine döner (INF).
var left_at := Vector3.INF
## Host'ta: kaç saniyedir kıpırdamıyor.
var still := 0.0

var _model: Node3D
var _grip: HandGrip
var _growing: Tween
var _box := CollisionShape3D.new()
var _net := NetItemBody.new()

## Sahneye girmeden önce çağrılır.
func setup(id: int, from: LevelMarker) -> void:
	item_id = id
	marker = from
	tag = from.tag
	value = from.value
	first_value = from.value
	large = from.large
	fragile = from.fragile
	star = from.star
	home = _home_at_marker()
	transform = home
	mass = ItemCatalog.mass(tag, large)
	_show_model(ItemCatalog.make_model(tag, large))
	size = ItemCatalog.bounds(_model).size.max(Vector3.ONE * 0.06)
	_grip = ItemGrips.of(tag, size)
	_box.shape = BoxShape3D.new()
	_box.shape.size = size
	_box.position.y = size.y * 0.5
	add_child(_box)
	freeze = true
	_net.name = "Net"
	_net.item_id = id
	add_child(_net)

func _ready() -> void:
	super()
	_set_solid(true)
	add_to_group(GROUP)

func is_bait() -> bool:
	return ItemCatalog.is_bait(tag)

## Kapalı bir şatonun kapısını açan eşya: değeri yoktur, arabaya konunca üssün olur.
func is_treasure() -> bool:
	return HideoutCatalog.TREASURES.has(tag)

## Arabaya konacak bir şey mi?
func is_haul() -> bool:
	return value > 0 or is_treasure()

## Yerde veya rafta mı, alınabilir mi?
func is_free() -> bool:
	return state == State.RESTING or state == State.LOOSE

## Tabanın ortası; nokta tutulan yerdir.
func _home_at_marker() -> Transform3D:
	var at := marker.global_transform.orthonormalized()
	at.origin.y -= InteractTuning.GRAB_HEIGHT
	return at

## Rafı yer değiştirdi: kimse dokunmadıysa eşya da onunla gider.
func follow_marker() -> void:
	home = _home_at_marker()
	if state == State.RESTING:
		global_transform = home

## Sahibin belinde: onunla gezer, kimseye çarpmaz. Yeri ağdan gelmez, her makine kendi gördüğü sahibe asar.
func wear(at: Transform3D) -> void:
	if collision_layer:
		_set_solid(false)
		_net.synced = false
	home = at
	global_transform = at

## Elin tuttuğu nokta. Rafta duran eşyada seviye planındaki noktanın kendisidir; devrilmiş büyük eşyada da
## tabandan yukarı aynı payla ölçülür ki yere düşen eşya uzanmayı zorlaştırmasın.
func grab_point() -> Vector3:
	if state == State.RESTING:
		return home.origin + Vector3.UP * InteractTuning.GRAB_HEIGHT
	var middle := global_transform * Vector3(0.0, size.y * 0.5, 0.0)
	var low := middle.y - _half_height()
	return Vector3(middle.x, minf(low + InteractTuning.GRAB_HEIGHT, middle.y), middle.z)

## Dönmüş kutunun düşeydeki yarı boyu.
func _half_height() -> float:
	var b := global_basis
	return (absf(b.x.y) * size.x + absf(b.y.y) * size.y + absf(b.z.y) * size.z) * 0.5

## Eldeyken küçülür; gövde değil yalnızca model ölçeklenir. longest: en uzun kenarı, 0 ise gerçek boyu.
## share: ne kadar küçüldüğü (0-1); başkası alırken el rafa varana kadar gerçek boyunda bekler.
func shrink_to(longest: float, share := 1.0) -> void:
	if _growing:
		_growing.kill()
	var now := size[size.max_axis_index()]
	_model.scale = Vector3.ONE * (lerpf(1.0, minf(longest / now, 1.0), share) if longest > 0.0 else 1.0)

## Elden çıkan eşya düşerken gerçek boyuna döner.
func _grow_back() -> void:
	_growing = create_tween()
	_growing.tween_property(_model, ^"scale", Vector3.ONE, GROW_TIME)

## Kendi elinde ekranda en çok bu kadar uzun durur. İnce uzun eşya ekranı kapatmaz, daha uzun kalabilir.
func view_length() -> float:
	var longest := size[size.max_axis_index()]
	var across := maxf(size.x, size.z) if size.max_axis_index() == Vector3.AXIS_Y else maxf(size.y, minf(size.x, size.z))
	return clampf(sqrt(InteractTuning.VIEW_AREA * longest / across), InteractTuning.VIEW_SIZE, InteractTuning.VIEW_LONG)

## Başkasının gözünden, elde en çok bu kadar uzun durur: avuca sığmayan yığın havada kalmasın diye küçülür.
func worn_length(girth: float) -> float:
	var wide := maxf(size.x, size.z)
	return size[size.max_axis_index()] * minf(InteractTuning.PALM_WIDTH * maxf(girth, 1.0) / wide, 1.0) if _grip.kind == ItemGrips.PALM else 0.0

## Elin tutacağı yer, eşyanın o an göründüğü büyüklükte.
func grip() -> HandGrip:
	return _grip.scaled(_model.scale.x)

func half_width() -> float:
	return maxf(size.x, size.z) * 0.5

## Tabanı buraya konunca bir şeyin içine girmiyor mu?
func fits_at(at: Vector3) -> bool:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _box.shape
	query.collision_mask = BodyTuning.SOLID | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
	query.exclude = [get_rid()]
	query.transform.origin = at + _box.position
	return get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()

## Her makinede aynı sonucu verir. LOOSE durumunda gövdeyi host ayrıca release() ile bırakır;
## istemcide konum ItemSync'ten akar.
func apply(p_state: State, p_holder: int, p_slot: int, p_value: int, at: Transform3D) -> void:
	var was := state
	state = p_state
	holder = p_holder
	slot = p_slot
	value = p_value
	if state == was:
		return
	_net.synced = is_free()
	_set_solid(is_free())
	if is_free():
		add_to_group(GROUP)
	else:
		remove_from_group(GROUP)
	visible = state not in [State.SECURED, State.HELD, State.USED]
	if state == State.LOOSE:
		_grow_back()
	else:
		shrink_to(0.0)
	if state != State.LOOSE:
		freeze = true
		thrower = 0
	if state != State.HELD and state != State.SNATCHED:
		global_transform = at
	if state == State.PLACED:
		_show_model(ItemCatalog.make_bowl(tag, true))
	elif state == State.EMPTY:
		_show_model(ItemCatalog.make_bowl(tag, false))

## Fırlatılan eşya, düşen ve yerde duran eşyadan farklı olarak şato sahibine de çarpar.
func aim_at_creatures(p_thrower: int, from: Vector3) -> void:
	thrower = p_thrower
	thrown_from = from
	collision_mask |= BodyTuning.LAYER_CREATURE

## Elden çıkarken değdiği oyuncu ya da canlı. Büyük eşya gövdenin epey önünde belirir: dibindeki ya onun içinde
## kalır (motor onu yavaşça dışarı iter, çarpma saymaz) ya da eşya onun arkasına düşer.
func touching(p_thrower: PlayerBody) -> CollisionObject3D:
	var back := to_local(p_thrower.global_position).z
	var path := BoxShape3D.new()
	path.size = Vector3(0.1, size.y, maxf(absf(back), 0.01))
	var query := PhysicsShapeQueryParameters3D.new()
	query.collision_mask = BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_CREATURE
	query.exclude = [p_thrower.get_rid()]
	for shape: BoxShape3D in [path, _box.shape]:
		query.shape = shape
		query.transform = global_transform.translated_local(Vector3(0.0, size.y * 0.5, back * 0.5 if shape == path else 0.0))
		var hits := get_world_3d().direct_space_state.intersect_shape(query, 1)
		if hits:
			return hits[0].collider
	return null

func forget_thrower() -> void:
	thrower = 0
	collision_mask &= ~BodyTuning.LAYER_CREATURE

func _set_solid(on: bool) -> void:
	collision_layer = BodyTuning.LAYER_ITEM if on else 0
	collision_mask = (BodyTuning.LAYER_WORLD | BodyTuning.LAYER_PLAYER | BodyTuning.LAYER_ITEM
			| BodyTuning.LAYER_DOOR) if on else 0

func _show_model(model: Node3D) -> void:
	if _model:
		_model.queue_free()
	_model = model
	add_child(model)
