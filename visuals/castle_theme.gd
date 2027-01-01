class_name CastleTheme
extends Resource
## Bir şatonun rengi, ışığı ve havası. Hepsi `castle_themes.gd` içinde yazılıdır.

enum Weather { CLEAR, DRIZZLE, SNOW, MIST, EMBERS }
## Oda içinde havada süzülenler.
enum Motes { DUST, FEATHERS, BRASS, WISPS, PETALS, SALT, FROST, CONFETTI, BUBBLES, EMBERS }

## Duvarların dışında görünen.
enum Outside { FOREST, SEA }
## Avluda öbek öbek biten.
enum Bloom { DAISY, TULIP, MUSHROOM, CRYSTAL, COAL }
## Kulelerin çevresinde uçan.
enum Flyer { NONE, BAT, GULL, GOOSE, DRAKE, BALLOON }
## Pencereden ve çalıdan bakan hayvan.
enum Peeper { CAT, OWL, BAT, RABBIT, IMP, PIRATE }
## Odalarda duvar diplerine dökülen.
enum Litter { FISH_BONE, FEATHER, COG, PAGE, STARFISH, SHARD, BLOCK, SPLAT, BONE, COAL, STRAW, SHAVING, SOCK, EGGSHELL, LEAF, SWEET, YARN }
## Tavan kirişlerinden sarkan.
enum Hanging { FISH, GARLIC, CLOCK_WEIGHT, RAGS, SANDBAG, FLOATS, ICICLES, STARS, HERBS, CAGE, CHEESE, WHEAT, PLANTER, CRYSTAL }

@export var id: StringName
@export var outside := Outside.FOREST

@export_group("Gökyüzü")
@export var sky_top := Color("0b1230")
@export var sky_horizon := Color("3a4a86")
@export var hills := Color("141a38")
@export var moon := Color("fff3d6")
@export_range(0.0, 1.0) var clouds := 0.35
@export_range(0.0, 1.0) var stars := 0.8
## Arada bir uzaktan şimşek çakar; o gökte yıldız kaymaz.
@export var storm := false
## Kuzey ışıklarının gücü.
@export_range(0.0, 1.0) var aurora := 0.0
@export var aurora_color := Color("4dffc3")

@export_group("Işık")
@export var moonlight := Color("9db8ff")
@export var moonlight_energy := 0.9
@export var ambient := Color("6f7fc4")
@export var ambient_energy := 0.5
## Meşale, avize ve şöminenin ışığı.
@export var flame := Color("ffa657")
@export var flame_energy := 1.0
## Şato sahibi ararken alevlerin döndüğü renk.
@export var alarm := Color("ff6a3d")

@export_group("Hava")
@export var fog := Color("33406e")
@export var fog_density := 0.006
@export var weather := Weather.CLEAR
@export var motes := Motes.DUST
## Hava o kadar soğuk ki nefesler buharlaşır.
@export var cold := false

@export_group("Malzeme")
## Duvar, zemin ve merdiven modellerinin rengini çarpar.
@export var stone := Color.WHITE
@export var wood := Color.WHITE
@export var grass := Color("4f8a4a")
@export_range(0.5, 1.5) var saturation := 1.08
@export_range(0.5, 1.5) var contrast := 1.05

@export_group("Flama")
## Duvarlara asılan bezin modeli (`assets/props/`), rengi ve üstündeki arma (`materials/emblems/`).
## Saklanılan perdeler kırmızıdır; karışmasın diye flamalar başka renktedir.
@export var banner := &"banner_red"
@export var cloth := Color("2f5fa8")
@export var thread := Color("f2e0b8")
@export var emblem := &"paw"
## Halının rengi; saydamsa flamanınki.
@export var rug := Color.TRANSPARENT
## Koltukların ve yatak örtülerinin rengi; saydamsa halınınki.
@export var fabric := Color.TRANSPARENT
## Yalnız bu şatonun duvarlarına asılan küçük süsler (`assets/decor/trinket_<ad>.glb`), sırayla.
@export var trinkets: Array[StringName] = []
## Salonun ortasında duran sütuna sarılan ve onun üst katlardaki eşine sarılan (`assets/decor/pillar_<ad>.glb`); boşsa çıplaktır.
@export var pillar := &""
@export var pillar_above := &""
## Balkon ve merdiven korkuluğunun deseni (`assets/decor/rail_<ad>.glb`); boşsa düz taş korkuluk kalır.
@export var rail := &""
## Oda kapılarının kanadı (`assets/decor/door_<ad>.glb`, çift kanatlısı `_wide`); boşsa düz tahta kapı kalır.
@export var door := &""
## Saklanılan dolabın, sandığın ve kornişin tahtasına sürülen boya; saydamlığı ne kadar örttüğü (`HidingLooks`).
@export var stain := Color.TRANSPARENT

@export_group("Avlu")
## Planın ağaç koyduğu yere dikilenler (`assets/structure/`); birkaç taneyse yan yana duranlar sırayla değişir.
@export var trees: Array[StringName] = [&"tree", &"tree_b"]
## Planın çit koyduğu yere dikilenler: sıranın başına ilki, arkasına sonuncusu gelir.
@export var hedges: Array[StringName] = [&"hedge"]
## Ağaçların yaprakları; saydamsa çimin rengindedir.
@export var canopy := Color.TRANSPARENT
## Duvarların dışındaki ormanın ağacı. Pencereden ve kaçış yolundan görünür; yaprağı `canopy` rengindedir.
@export var forest := &"tree_far"
## Planın kuyu koyduğu yere konan (`assets/structure/`).
@export var well := &"well"
## Çimdeki patikaların basamak taşları (`assets/decor/`); sırayla dizilirler. Boşsa patika topraktır (`SteppingStones`).
@export var steps: Array[StringName] = []
## Avluya bakan duvarların çörteni (`assets/decor/`); boşsa yoktur (`Gargoyles`).
@export var gargoyle := &""
@export var bloom := Bloom.DAISY
## Öbekteki çiçekler sırayla bu renkleri alır.
@export var petals: Array[Color] = [Color("ffffff"), Color("ffe88a"), Color("ffd0dc")]
## Karanlıkta kendi ışığı.
@export_range(0.0, 3.0) var bloom_glow := 0.0

@export_group("Kule")
## Külahların kiremit sıraları bu iki renkle birer atlar.
@export var roof := Color("4d6fa8")
@export var roof_band := Color("3f5d92")

## Avluda ayağa bulaşıp içeride iz bırakan (kar, çamur, is); saydamlığı izin koyuluğu. Saydamsa iz kalmaz.
@export var dirt := Color.TRANSPARENT

@export var litter := Litter.PAGE
@export var hanging := Hanging.HERBS
## Tavan köşelerinin ne kadarında örümcek ağı var, 0-1.
@export_range(0.0, 1.0) var webs := 0.35

@export_group("Gece canlıları")
## Balonlar çiçeklerin renklerini (`petals`) alır.
@export var flyer := Flyer.BAT
@export var flyer_color := Color("33294e")
## Ateş böceklerinin ışığı; saydamsa yoktur.
@export var fireflies := Color.TRANSPARENT
## Pencereden ve çalıdan bakan hayvanın gözleri.
@export var eyes := Color("ffd84a")
@export var peeper := Peeper.CAT
