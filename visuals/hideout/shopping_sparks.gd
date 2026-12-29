class_name ShoppingSparks
extends Node3D
## Üste para harcanınca: tezgâhtan geliştirme alınca çekiç kıvılcımı, yıldızlar ve sıçrayan altınlar; raftan alet
## alınca birkaç altın. Neyin alındığını iki `hideout_changed` arasındaki farktan çıkarır.

const GOLD := Color("ffe27a")
const SPARK := Color("ffb04a")
const ABOVE := 0.22   # m, eşyanın ortası

var _bench: LevelMarker
var _rack: LevelMarker
var _upgrades := {}
var _tools: Array = []

func setup(_layout: LevelLayout, _theme: CastleTheme) -> void:
	for marker: LevelMarker in get_tree().get_nodes_in_group(LevelMarker.GROUPS[LevelMarker.Kind.STATION]):
		match marker.tag:
			&"bench":
				_bench = marker
			&"rack":
				_rack = marker

func show_state(state: Dictionary, sudden: bool) -> void:
	var upgrades: Dictionary = state.get("upgrades", {})
	var tools: Array = state.get("tools", [])
	if not sudden:
		var ids := HideoutCatalog.UPGRADES.keys()
		for id: StringName in upgrades:
			if upgrades[id] > _upgrades.get(id, 0) and _bench:
				_built(_place(_bench, ids.find(id)))
		var tags := HideoutCatalog.TOOLS.keys()
		for tag: StringName in tools:
			if tools.count(tag) > _tools.count(tag) and _rack:
				Particles.coin_burst(self, _place(_rack, tags.find(tag)), 3, 1.4)
	_upgrades = upgrades.duplicate()
	_tools = tools.duplicate()

## Durağın `i`. yeri; modelinde slot_N yoksa durağın ortası (`interact/stations.gd` gibi).
static func _place(marker: LevelMarker, i: int) -> Vector3:
	var slot := marker.model.find_child("slot_%d" % (i + 1), true, false) as Node3D if marker.model else null
	return (slot if slot else marker as Node3D).global_position + Vector3.UP * ABOVE

func _built(at: Vector3) -> void:
	Particles.flash(self, at, 0.42, GOLD)
	Particles.burst(self, at, 16, 0.7, Particles.box_mesh(0.018), SPARK, 3.2, 9.0)
	Particles.burst(self, at, 8, 1.0, Particles.star_mesh(0.07), GOLD, 2.0, 3.0)
	Particles.coin_burst(self, at, 8, 2.2)
	Particles.puff(self, at - Vector3.UP * ABOVE, 6, 0.35, Color(0.86, 0.78, 0.66, 0.45), 0.8)
