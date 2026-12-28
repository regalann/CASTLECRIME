class_name CastleLook
extends RefCounted
## Canlının modeli günün şatosuna göre değişir: sahibin kıyafeti, kara kedi.

const OWNER := "res://assets/characters/owner_%s.glb"
const FIRST_OWNER := "res://assets/characters/owner.glb"
const CAT := "res://assets/characters/cat.glb"
const BLACK_CAT := "res://assets/characters/cat_black.glb"
const BLACK_CAT_CASTLE := &"portrait_house"

## Bu düğümün bulunduğu şatonun kimliği; şato yoksa (deneme sahnesi) ilk şato.
static func castle_id(node: Node) -> StringName:
	var levels := node.get_tree().root.find_children("*", "Level", true, false)
	var day: int = (levels.back() as Level).day if not levels.is_empty() else 1
	return Castles.for_day(maxi(day, 1)).id

static func owner(castle: StringName) -> PackedScene:
	var path := OWNER % castle
	return load(path if ResourceLoader.exists(path) else FIRST_OWNER) as PackedScene

static func cat(castle: StringName) -> PackedScene:
	return load(BLACK_CAT if castle == BLACK_CAT_CASTLE else CAT) as PackedScene
