class_name CastleList
extends RefCounted
## Hangi gün hangi sahne açılır. Sıra ve engeller `core/castles.gd` içindedir; burada kurulmuş olanlar yazar.

const PATHS: Array[String] = [
	"res://levels/castles/castle_01.tscn",
	"res://levels/castles/castle_02.tscn",
	"res://levels/castles/castle_03.tscn",
	"res://levels/castles/castle_04.tscn",
	"res://levels/castles/castle_05.tscn",
	"res://levels/castles/castle_06.tscn",
	"res://levels/castles/castle_07.tscn",
	"res://levels/castles/castle_08.tscn",
	"res://levels/castles/castle_09.tscn",
	"res://levels/castles/castle_10.tscn",
]

## Soygunlar arasında dönülen üs. Günü yoktur (`Castles.HIDEOUT`), bu yüzden listeye girmez.
const HIDEOUT := "res://levels/castles/hideout.tscn"

## Günün şatosunun sahne yolu. Şatolar bitince baştan başlar; hedef yine artar.
static func scene_for_day(day: int) -> String:
	return PATHS[posmod(day - 1, PATHS.size())]
