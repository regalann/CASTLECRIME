class_name CastleList
extends RefCounted
## Hangi gün hangi şatoda geçilir. Yeni şato, listenin sonuna bir satırdır.

const PATHS: Array[String] = [
	"res://levels/castles/castle_01.tscn",
]

## Günün şatosunun sahne yolu. Şatolar bitince baştan başlar; hedef yine artar.
static func scene_for_day(day: int) -> String:
	return PATHS[posmod(day - 1, PATHS.size())]
