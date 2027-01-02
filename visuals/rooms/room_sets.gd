class_name RoomSets
extends RefCounted
## Adı ne odası olduğunu söyleyen odaların kendi süsü: çamaşırhaneye çamaşır ipi, kömürlüğe kömür, müzeye balina.
## Burada yazmayan oda şatonun genel süslerini giyer. Yalnız odanın adına bakar, koordinat bilmez.

## Tavanın altında duvardan duvara gerilen ipe dizilenler.
enum Line { NONE, GARMENTS, TOWELS, PENNANTS, SWEETS, NOTES, BULBS }
## Duvar dibine yığılan, üstüne basılan.
enum Heap { NONE, COAL, GRAIN, STRAW, SHAVINGS, SAND, SNOW, VEGETABLES, FLOUR, FLOWERS, BOOKS, CLOTHES, LUGGAGE, ARMS, TOYS, CORAL, ESCAPE }
## Odanın ortasında tavana asılı tek büyük parça.
enum Big { NONE, WHALE, AIRSHIP, PLANETS, DRAGON }
## Halı serilmeyen odanın ortasındaki.
enum Ground { NONE, MAT, DRILL, STONES, GEAR, CANVAS, SLATS, SWEET, GAME, DIAL, STAR, CIRCLE, TRACKS }

const L := CastleTheme.Litter
const H := CastleTheme.Hanging
const P := WallPegs.Kind
const G := Ground

const FARM := { &"heap": Heap.STRAW, &"litter": L.STRAW, &"hanging": H.WHEAT, &"ground": G.STONES }
const GARDEN := { &"heap": Heap.FLOWERS, &"litter": L.LEAF, &"hanging": H.PLANTER, &"ivy": true, &"pegs": [P.HERBS] }
const LARDER := { &"heap": Heap.VEGETABLES, &"ground": G.SLATS }
const SMITHY := { &"heap": Heap.COAL, &"litter": L.COAL, &"ground": G.GEAR }
const WORKS := { &"ground": G.GEAR }
const READING := { &"heap": Heap.BOOKS }
const PLAY := { &"line": Line.PENNANTS, &"heap": Heap.TOYS }
const LUGGAGE := { &"heap": Heap.LUGGAGE }
const MUSIC := { &"line": Line.NOTES }

## Odanın adı ya da adındaki bir sözcük.
const BY_NAME: Dictionary[String, Dictionary] = {
	"laundry": { &"line": Line.GARMENTS, &"heap": Heap.CLOTHES, &"litter": L.SOCK },
	"maid": { &"line": Line.GARMENTS, &"litter": L.SOCK },
	"crew": { &"line": Line.GARMENTS, &"heap": Heap.CLOTHES, &"litter": L.SOCK },
	"costumes": { &"line": Line.GARMENTS, &"heap": Heap.CLOTHES },
	"bedroom": { &"heap": Heap.CLOTHES }, "guest": LUGGAGE, "cloakroom": LUGGAGE,
	"sauna": { &"line": Line.TOWELS, &"litter": L.LEAF, &"pegs": [P.WHISKS] },
	"dairy": { &"hanging": H.CHEESE, &"pegs": [P.CHEESES], &"ground": G.SLATS }, "rum": { &"ground": G.SLATS },
	"granary": { &"heap": Heap.GRAIN, &"litter": L.STRAW, &"hanging": H.WHEAT, &"ground": G.STONES },
	"barn": FARM, "loft": FARM, "coop": FARM, "feed_store": FARM,
	"hatchery": { &"heap": Heap.STRAW, &"litter": L.EGGSHELL, &"ground": G.STONES },
	"coal": SMITHY,
	"forge": SMITHY,
	"foundry": SMITHY,
	"parts": WORKS, "belfry": WORKS, "machine": { &"ground": G.DIAL },
	"sculptures": { &"ground": G.STAR }, "laboratory": { &"ground": G.CIRCLE }, "parade": { &"ground": G.GAME, &"beside": G.TRACKS },
	"workshop": { &"heap": Heap.SHAVINGS, &"litter": L.SHAVING, &"ground": G.CANVAS },
	"scenery": { &"heap": Heap.SHAVINGS, &"litter": L.SHAVING, &"ground": G.CANVAS }, "back": { &"ground": G.CANVAS },
	"hourglass": { &"heap": Heap.SAND, &"ground": G.GEAR },
	"crystal_cave": { &"hanging": H.CRYSTAL, &"pegs": [P.CRYSTALS, P.CRYSTALS, P.CRYSTALS] },
	"pantry": LARDER, "cellar": { &"heap": Heap.VEGETABLES, &"ground": G.STONES }, "storage": LARDER, "cold_store": LARDER,
	"kitchen": { &"heap": Heap.FLOUR, &"ground": G.MAT },
	"library": READING, "archive": READING, "study": READING, "attic": READING,
	"greenhouse": GARDEN, "conservatory": GARDEN, "garden": GARDEN, "shed": GARDEN,
	"makeup": { &"line": Line.BULBS, &"pegs": [P.MIRROR, P.WIGS] },
	"wigs": { &"line": Line.BULBS, &"pegs": [P.WIGS, P.MIRROR] },
	"rehearsal": MUSIC, "music": MUSIC, "instruments": MUSIC,
	"barracks": { &"line": Line.PENNANTS, &"pegs": [P.BUSBIES], &"ground": G.DRILL },
	"guard": { &"heap": Heap.ARMS, &"pegs": [P.BUSBIES], &"ground": G.DRILL }, "armory": { &"heap": Heap.ARMS, &"ground": G.DRILL },
	"trains": PLAY, "nursery": PLAY, "dollhouse": PLAY,
	"candy": { &"line": Line.SWEETS, &"litter": L.SWEET, &"ground": G.SWEET },
	"charts": { &"pegs": [P.MAPS] }, "command": { &"pegs": [P.MAPS] },
	"museum": { &"big": Big.AIRSHIP }, "observatory": { &"big": Big.PLANETS },
	"trophies": { &"big": Big.DRAGON },
	"cat_room": { &"litter": L.YARN },
	"tea": { &"pegs": [P.CUPS] }, "family": { &"pegs": [P.CUPS] }, "buffet": { &"pegs": [P.CUPS], &"ground": G.MAT },
}
## Kar yağan şatoda başka olanlar.
const IN_SNOW: Dictionary[String, Dictionary] = {
	"workshop": { &"heap": Heap.SNOW }, "ice_cave": { &"heap": Heap.SNOW }, "museum": { &"big": Big.WHALE },
}

## Denizin kıyısındaki şatonun bodrumu: gel-git ne getirdiyse duvar dibindedir.
const BY_THE_SEA := { &"heap": Heap.CORAL }
## Zindan: önceki tutsağın yarım kalmış kaçışı.
const IN_CELL := { &"heap": Heap.ESCAPE }

static func of(room: LevelLayout.Room, theme: CastleTheme) -> Dictionary:
	if room.id == &"dungeon":
		return IN_CELL
	if room.open_sky or room.dead_end or room.id in Treasury.ROOMS:
		return {}
	if room.level < 0 and theme.outside == CastleTheme.Outside.SEA:
		return BY_THE_SEA
	for word: String in [String(room.id)] + Array(String(room.id).split("_")):
		if theme.weather == CastleTheme.Weather.SNOW and IN_SNOW.has(word):
			return IN_SNOW[word]
		if BY_NAME.has(word):
			return BY_NAME[word]
	return {}

## Odanın adından bilinen, temaya bağlı olmayan.
static func _by_name(room: LevelLayout.Room, what: StringName, otherwise: Variant) -> Variant:
	for word: String in [String(room.id)] + Array(String(room.id).split("_")):
		if BY_NAME.has(word):
			return BY_NAME[word].get(what, otherwise)
	return otherwise

## Duvarına asılacaklar.
static func pegs_of(room: LevelLayout.Room) -> Array:
	return _by_name(room, &"pegs", [])

## Kar yağsa da deniz bassa da aynıdır.
static func ground_of(room: LevelLayout.Room) -> Ground:
	return Ground.NONE if room.open_sky or room.dead_end or room.id in Treasury.ROOMS else _by_name(room, &"ground", Ground.NONE)

## Çok büyük odada ortadakinin yanına serilen ikincisi.
static func beside_of(room: LevelLayout.Room) -> Ground:
	return _by_name(room, &"beside", Ground.NONE)

static func line_of(room: LevelLayout.Room, theme: CastleTheme) -> Line:
	return of(room, theme).get(&"line", Line.NONE)

static func heap_of(room: LevelLayout.Room, theme: CastleTheme) -> Heap:
	return of(room, theme).get(&"heap", Heap.NONE)

static func big_of(room: LevelLayout.Room, theme: CastleTheme) -> Big:
	return of(room, theme).get(&"big", Big.NONE)

## Duvarına sarmaşık tırmanan kapalı bahçe.
static func has_ivy(room: LevelLayout.Room, theme: CastleTheme) -> bool:
	return of(room, theme).get(&"ivy", false)

static func litter_of(room: LevelLayout.Room, theme: CastleTheme) -> CastleTheme.Litter:
	return of(room, theme).get(&"litter", theme.litter)

## Tavanında ip ya da büyük parça olan odanın kirişinden başka şey sarkmaz.
static func has_busy_ceiling(room: LevelLayout.Room, theme: CastleTheme) -> bool:
	return line_of(room, theme) != Line.NONE or big_of(room, theme) != Big.NONE

static func hanging_of(room: LevelLayout.Room, theme: CastleTheme) -> CastleTheme.Hanging:
	return of(room, theme).get(&"hanging", theme.hanging)
