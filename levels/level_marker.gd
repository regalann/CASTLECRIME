@tool
class_name LevelMarker
extends Marker3D
## Şatodaki anlamlı bir nokta: eşya, saklanma yeri, kedi yatağı, kapı...
## Diğer sistemler sahnedeki yolu değil, `Level.markers(kind)` sonucunu veya grubu kullanır.

enum Kind { LOOT, HIDE, PLAYER_SPAWN, CAT_BED, OWNER_BED, PATROL, MILK, DOOR, CELL }

const GROUPS: Dictionary[Kind, StringName] = {
	Kind.LOOT: &"level_loot",
	Kind.HIDE: &"level_hide",
	Kind.PLAYER_SPAWN: &"level_player_spawn",
	Kind.CAT_BED: &"level_cat_bed",
	Kind.OWNER_BED: &"level_owner_bed",
	Kind.PATROL: &"level_patrol",
	Kind.MILK: &"level_milk",
	Kind.DOOR: &"level_door",
	Kind.CELL: &"level_cell",
}

@export var kind: Kind
## Kendi türü içinde 0'dan başlar ve her makinede aynıdır; ağda bu gönderilir.
@export var id: int
## Ne olduğu: eşyada "crown", saklanmada "chest", kapıda "door" gibi.
@export var tag: StringName
## Bulunduğu oda. Kapıda iki odanın adı "a|b" biçimindedir.
@export var room: StringName

@export_group("Eşya")
@export var value: int
@export var large: bool
@export var fragile: bool

@export_group("Saklanma")
## İçeri sığan en uzun oyuncu; INF sınırsızdır.
@export var max_height := INF

@export_group("Kapı")
## Açıklığın eni ve yüksekliği.
@export var opening: Vector2

## Bu eşyaya yerden uzanmak için gereken boy.
func needed_height() -> float:
	return position.y - Tuning.REACH_ABOVE_HEAD

func needs_transfer() -> bool:
	return needed_height() > Tuning.HEIGHT_BASE
