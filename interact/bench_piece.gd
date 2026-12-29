class_name BenchPiece
extends StationPiece
## Tezgâhtaki kalıcı geliştirme. Önündeki çiviler alınan basamakları gösterir. E basılı tutularak alınır.

const STUD_GAP := 0.07
const STUDS_AT := 0.24   # m, geliştirmenin önünde
const BOUGHT := Color("ffc93c")
const LEFT := Color("4b4d58")

var id: StringName
var _level := 0
var _studs: Array[MeshInstance3D] = []

func _init(p_id: StringName) -> void:
	super()
	id = p_id
	_show(ItemCatalog.make_model(StringName("upgrade_" + id), false))
	var most := HideoutCatalog.max_level(id)
	for i in most:
		var stud := MeshInstance3D.new()
		stud.position = Vector3((i - (most - 1) * 0.5) * STUD_GAP, 0.0, STUDS_AT)
		stud.material_override = LowPoly.paint()
		add_child(stud)
		_studs.append(stud)

func refresh(sudden: bool) -> void:
	var now := stations.level(id)
	if now > _level and not sudden:
		_pop(&"item/pick_coins")
	_level = now
	for i in _studs.size():
		_studs[i].mesh = _stud(i < now)

static func _stud(bought: bool) -> Mesh:
	return Particles.keep([&"bench stud", bought], func() -> Resource:
		var pen := LowPoly.new()
		pen.lathe(PackedVector2Array([Vector2(0.0, 0.022), Vector2(0.016, 0.016), Vector2(0.024, 0.0)]), 8, BOUGHT if bought else LEFT)
		return pen.commit())

func _offer() -> InteractOffer:
	var o := InteractOffer.new(InteractOffer.BUY, StringName("UPGRADE_" + String(id).to_upper()))
	o.value = HideoutCatalog.upgrade_price(id, _level)
	o.hold_time = InteractTuning.BUY_TIME
	if o.value == 0:
		o.block(InteractOffer.MAXED)
	elif o.value > stations.money:
		o.block(InteractOffer.TOO_EXPENSIVE)
	return o

func perform(_peer_id: int) -> void:
	EventBus.hideout_upgrade_requested.emit(id)
