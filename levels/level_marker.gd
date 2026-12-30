@tool
class_name LevelMarker
extends Marker3D
## Şatodaki anlamlı bir nokta: eşya, saklanma yeri, engel, kapı...
## Diğer sistemler sahnedeki yolu değil, `Level.markers(kind)` sonucunu veya grubu kullanır.
## Yönü +Z'dir: saklanma yerinden çıkılan, kapının açıldığı, engelin baktığı taraf.

enum Kind { LOOT, HIDE, PLAYER_SPAWN, OWNER_BED, PATROL, HAZARD, SWITCH, TOOL, DOOR, CELL, LIGHT, STATION, TREASURE, SAFE }

const GROUPS: Dictionary[Kind, StringName] = {
	Kind.LOOT: &"level_loot",
	Kind.HIDE: &"level_hide",
	Kind.PLAYER_SPAWN: &"level_player_spawn",
	Kind.OWNER_BED: &"level_owner_bed",
	Kind.PATROL: &"level_patrol",
	Kind.HAZARD: &"level_hazard",
	Kind.SWITCH: &"level_switch",
	Kind.TOOL: &"level_tool",
	Kind.DOOR: &"level_door",
	Kind.CELL: &"level_cell",
	Kind.LIGHT: &"level_light",
	Kind.STATION: &"level_station",
	Kind.TREASURE: &"level_treasure",
	Kind.SAFE: &"level_safe",
}
## Eşya, özel eşya, çare ve kasa noktası tutulan yerdir; tabanı bunun kadar altındadır.
const GRIP := 0.15

@export var kind: Kind
## Kendi türü içinde 0'dan başlar ve her makinede aynıdır; ağda bu gönderilir.
@export var id: int
## Ne olduğu. Eşyada `assets/loot/` altındaki modelin adı ("crown"), saklanmada "chest",
## engelde `core/castles.gd` etiketi ("cat"), kolda bağlı olduğu engelin etiketi, çarede "milk",
## üsteki durakta "map", "bench", "rack", "dart", "cards", "trophies", "hats" ya da "scores", özel eşyada "invitation", kasada "safe".
@export var tag: StringName
## Bulunduğu oda. Kapıda iki odanın adı "a|b" biçimindedir.
@export var room: StringName
## Yürünen zeminin yüksekliği (kat).
@export var floor_y: float
## Bu noktaya ait, sahnede duran model: kapı duvarı, dolap, yatak. Yoksa boştur.
var model: Node3D

@export_group("Eşya")
@export var value: int
@export var large: bool
@export var fragile: bool
## Gecenin gözdesi: şatonun en değerli parçası.
@export var star: bool

@export_group("Saklanma")
## İçeri sığan en uzun oyuncu; INF sınırsızdır.
@export var max_height := INF

@export_group("Kapı")
## Açıklığın eni ve yüksekliği.
@export var opening: Vector2

@export_group("Engel ve durak")
## Devriye veya hareket yolu, bölümün eksenlerinde. Boşsa engel yerindedir.
@export var path: PackedVector3Array
## Engelin etki alanı, bölümün eksenlerinde. Hacmi yoksa alanı yoktur.
@export var zone: AABB
## Engele ve durağa özel ayarlar; anahtarları levels/docs/plan.md içinde.
@export var settings: Dictionary

## Bu eşyaya yerden uzanmak için gereken boy.
func needed_height() -> float:
	return position.y - floor_y - Tuning.REACH_ABOVE_HEAD

func needs_transfer() -> bool:
	return needed_height() > Tuning.HEIGHT_BASE
