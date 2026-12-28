class_name LidEffects
extends Node3D
## Arkadaşının dışarıdan tuttuğu kapağa içeriden yüklenilirken her vuruşta kenarlarından çıkan toz ve zorlanma
## çizgileri, sonunda kapağın fırladığı an. Kapağı `interact/hide_spot.gd` sarsar, vuruşlar onunla aynı anda gelir.

const FIRST := HideSpot.RATTLE * 0.6   # sn, kapağın yerine ilk çarpışı
const GROWN := 7.0                     # bu kadar vuruşta en güçlü hâline varır
const SHAKE := Vector2(0.02, 0.07)     # m, ilk ve en güçlü vuruşta dibindekinin ekranı
const REACH := 2.6                     # m
const LINES := Color(1.0, 1.0, 1.0, 0.85)
const SPLINTER := Color("a8683c")
## Kapaklı saklanma yerleri, kendi ekseninde (+Z önü): kapağın ortası ve yan kenarının ona uzaklığı (m).
const LIDS: Dictionary[StringName, Array] = {
	&"wardrobe": [Vector3(0.0, 1.45, 0.45), 0.52], &"chest": [Vector3(0.0, 0.85, 0.40), 0.52],
}

## Yüklenilen yer -> sıradaki vuruşa kalan süre (sn).
var _next: Dictionary[int, float] = {}
var _blows: Dictionary[int, int] = {}

func _ready() -> void:
	EventBus.hide_state_changed.connect(_on_state)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void: _next.clear())
	EventBus.session_ended.connect(func(_reason: StringName) -> void: _next.clear())

func _on_state(spot_id: int, state: int) -> void:
	if state & HideSpot.PUSHING == 0:
		_next.erase(spot_id)
	elif not _next.has(spot_id):
		_next[spot_id] = FIRST
		_blows[spot_id] = 0
	if state & HideSpot.SLAMMED:
		_fly_open(spot_id)

func _process(delta: float) -> void:
	for spot_id: int in _next.keys():
		_next[spot_id] -= delta
		if _next[spot_id] <= 0.0:
			_next[spot_id] += HideSpot.RATTLE
			_blows[spot_id] += 1
			_blow(spot_id, minf(_blows[spot_id] / GROWN, 1.0))

func _blow(spot_id: int, force: float) -> void:
	var spot := find(get_tree(), spot_id)
	if spot == null or not LIDS.has(spot.get(&"tag")):
		return
	var lid: Array = LIDS[spot.get(&"tag")]
	for side: float in [-1.0, 1.0]:
		var edge: Vector3 = spot.global_transform * (lid[0] + Vector3.RIGHT * side * lid[1])
		var way := spot.global_basis * Vector3(side, 0.55, 0.35).normalized()
		Particles.streaks(self, edge, 2 + roundi(force * 3.0), snappedf(lerpf(0.16, 0.34, force), 0.06), 0.14, way, LINES)
		Particles.puff(self, edge, 3, snappedf(lerpf(0.2, 0.45, force), 0.1), WorldEffects.DUST, 0.8)
	_shake(spot, lerpf(SHAKE.x, SHAKE.y, force))

## Kapak ardına kadar açıldı: önündekine çarpmıştır.
func _fly_open(spot_id: int) -> void:
	var spot := find(get_tree(), spot_id)
	if spot == null or not LIDS.has(spot.get(&"tag")):
		return
	var at: Vector3 = spot.global_transform * LIDS[spot.get(&"tag")][0]
	Particles.puff(self, at, 12, 0.8, WorldEffects.DUST, 2.0)
	Particles.burst(self, at, 9, 0.8, Particles.puff_mesh(0.035), SPLINTER, 3.4, 7.0)
	_shake(spot, SHAKE.y)

func _shake(spot: Node3D, strength: float) -> void:
	var shake: CameraShake = get_tree().get_first_node_in_group(CameraShake.GROUP)
	if shake:
		shake.at(spot.global_position + Vector3.UP, strength, REACH)

## Şatodaki saklanma yeri; yoksa null.
static func find(tree: SceneTree, spot_id: int) -> Node3D:
	for marker: Node3D in tree.get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.HIDE]):
		if marker.get(&"id") == spot_id:
			return marker
	return null
