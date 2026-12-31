class_name LevelKit
extends RefCounted
## `assets/` modellerine tek kapı: açar, ölçer, üstüne eşya konan yüzeyleri bilir.
## Modeller klasör adıyla çağrılır: "furniture/table_long".

const ROOT := "res://assets/%s.glb"

## Üstüne eşya konan yüzeylerin yüksekliği, modelin başlangıç noktasından.
## Burada olmayan modelde en üst nokta kullanılır.
const SURFACES: Dictionary[StringName, Array] = {
	&"furniture/bookcase_tall": [1.10, 2.60],
	&"furniture/shelves": [0.96, 2.16],
	&"furniture/shelf_large": [0.08],
	&"furniture/shelf_small": [0.08],
	&"furniture/shelf_a_big": [0.08],
	&"furniture/shelf_a_small": [0.08],
	&"furniture/fireplace": [1.67],
	&"furniture/kitchen_stove": [0.95],
	&"furniture/barrel_large": [1.55],
	&"furniture/barrel_small": [0.80],
	&"furniture/keg": [1.42],
	&"furniture/chest": [0.98],
	&"furniture/crates_stacked": [1.44],
	&"furniture/trunk_large_a": [0.76],
	&"furniture/trunk_medium_a": [0.55],
	&"furniture/couch": [0.40],
	&"furniture/armchair": [0.40],
	&"obstacles/wall_safe": [0.062],
	&"hideout/map_table": [0.806],
	&"hideout/workbench": [0.865],
	&"hideout/tool_shelf": [0.55, 1.13],
	&"hideout/card_table": [0.808],
}
## Milleri odaya uzanan modellerin yerde kapladığı yer; millerin altından geçilir. Ötekilerde bütün kutudur.
const BODIES: Dictionary[StringName, AABB] = {
	&"hideout/mill_gears": AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 11.5, 2.0)),
}

## Hazine modellerinin ortak dokusu. bounds() modeli açıp bırakır; doku burada tutulmasa her modelde diskten yeniden okunur,
## şatoyu tek başına kuran denemeler kat kat yavaşlar.
const SHARED_TEXTURES: Array[Texture2D] = [
	preload("res://assets/textures/treasure.png"),
	preload("res://assets/textures/treasure_finish.png"),
	preload("res://assets/textures/treasure_glow.png"),
]

static var _bounds: Dictionary[StringName, AABB] = {}

static func exists(key: StringName) -> bool:
	return ResourceLoader.exists(ROOT % key)

static func create(key: StringName) -> Node3D:
	return (load(ROOT % key) as PackedScene).instantiate() as Node3D

## Modelin kendi eksenlerindeki kutusu.
static func bounds(key: StringName) -> AABB:
	if not _bounds.has(key):
		var model := create(key)
		var box := AABB()
		var first := true
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var to_model := mesh.transform
			var parent := mesh.get_parent()
			while parent != model and parent is Node3D:
				to_model = (parent as Node3D).transform * to_model
				parent = parent.get_parent()
			box = to_model * mesh.get_aabb() if first else box.merge(to_model * mesh.get_aabb())
			first = false
		model.free()
		_bounds[key] = box
	return _bounds[key]

static func body(key: StringName) -> AABB:
	return BODIES[key] if key in BODIES else bounds(key)

static func surface(key: StringName, index := 0) -> float:
	return SURFACES[key][index] if key in SURFACES else bounds(key).end.y
