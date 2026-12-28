class_name Castles
extends RefCounted
## On şatonun sırası ve engelleri. Tasarımı: docs/satolar.md. Sahibi: mimari masası.
## Her gün bir şatodur; phase_changed günü taşıdığı için her makine şatoyu buradan bulur.
## Sahne yolu levels/ içindedir: CastleList.scene_for_day(gün).

## Yeni bir bölümün başladığı günler. Kaybeden ekip bölümünün başına döner.
const CHAPTER_STARTS := [1, 4, 7]

## "new" o şatoda tanıtılan, "back" önceki şatolardan geri gelen engellerdir.
## Etiketler bütün masalarda aynıdır: planda, yapay zekâda, seste ve modelde.
const LIST: Array[Dictionary] = [
	{ "id": &"cat_castle", "new": [&"cat"], "back": [] },
	{ "id": &"goose_manor", "new": [&"geese", &"creaky_floor"], "back": [] },
	{ "id": &"clock_tower", "new": [&"clock_gong", &"cuckoo"], "back": [&"creaky_floor"] },
	{ "id": &"portrait_house", "new": [&"portrait", &"ghost"], "back": [&"cat"] },
	{ "id": &"opera_castle", "new": [&"glass", &"voice_door"], "back": [&"clock_gong"] },
	{ "id": &"pirate_fort", "new": [&"tide", &"parrot"], "back": [&"voice_door"] },
	{ "id": &"ice_castle", "new": [&"wind", &"penguins"], "back": [&"glass"] },
	{ "id": &"toy_castle", "new": [&"soldiers", &"height_gate"], "back": [&"cuckoo"] },
	{ "id": &"alchemist_castle", "new": [&"fog", &"mimic"], "back": [&"parrot", &"portrait"] },
	{ "id": &"dragon_castle", "new": [&"dragon", &"gold_floor"], "back": [&"cat", &"voice_door", &"height_gate"] },
]

static func count() -> int:
	return LIST.size()

## Günün şatosu; ilk gün 1.
static func for_day(day: int) -> Dictionary:
	return LIST[clampi(day, 1, LIST.size()) - 1]

## Şatoda karşılaşılan bütün engeller, yeniler önce.
static func obstacles(day: int) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(for_day(day).new + for_day(day).back)
	return out

static func is_last_day(day: int) -> bool:
	return day >= LIST.size()

## Bu günde kaybeden ekibin döneceği gün.
static func chapter_start(day: int) -> int:
	var start := 1
	for first: int in CHAPTER_STARTS:
		if day >= first:
			start = first
	return start

## O günün şatosundaki bütün eşyaların toplam değeri, beş kişiye göre.
static func loot_total(day: int) -> int:
	var t := clampf(inverse_lerp(1.0, LIST.size(), day), 0.0, 1.0)
	var ratio := lerpf(CastleTuning.LOOT_RATIO_FIRST, CastleTuning.LOOT_RATIO_LAST, t)
	return roundi(DayRules.quota(day) * ratio / 10.0) * 10
