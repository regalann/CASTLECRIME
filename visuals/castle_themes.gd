class_name CastleThemes
extends RefCounted
## On şatonun görünümü, gün sırasıyla. Kimlikler `core/castles.gd` ile aynıdır.
## Yazılmayan alan `CastleTheme` içindeki varsayılanı alır.

const T := CastleTheme.Weather
const M := CastleTheme.Motes
const B := CastleTheme.Bloom
const F := CastleTheme.Flyer
const L := CastleTheme.Litter
const H := CastleTheme.Hanging
const P := CastleTheme.Peeper

const LIST: Array[Dictionary] = [
	# Sıcak, uykulu, turuncu mum ışığı; kedinin rengi.
	{ "id": &"cat_castle", "trees": [&"tree_cat", &"tree_fish"], "door": &"cat", "well": &"well_cat", "gargoyle": &"gargoyle_cat", "steps": [&"step_cat", &"step_cat_b"], "hedges": [&"hedge_cat"], "trinkets": [&"cat_perch", &"cat_scratcher"], "pillar": &"scratcher", "pillar_above": &"swag", "litter": L.FISH_BONE, "hanging": H.FISH, "fireflies": Color("d8ff7a"), "banner": &"banner_red", "cloth": Color("3a5f86"), "thread": Color("f4d9a4"), "emblem": &"paw", "ambient_energy": 0.6, "flame_energy": 1.25, "stone": Color("fff0dc"), "grass": Color("5b9150") },
	# Yağmurdan yeni çıkmış çiftlik; yeşil ve toprak.
	{ "id": &"goose_manor", "trees": [&"tree_goose", &"tree_apple"], "door": &"goose", "stain": Color("a8483c", 0.8), "well": &"well_goose", "gargoyle": &"gargoyle_goose", "steps": [&"step_goose", &"step_goose_b"], "hedges": [&"hedge_goose"], "rail": &"goose", "trinkets": [&"flying_geese", &"straw_wreath"], "litter": L.FEATHER, "hanging": H.GARLIC, "webs": 0.5, "dirt": Color("3a2c1a", 0.7), "peeper": P.OWL, "flyer": F.GOOSE, "flyer_color": Color("e8ecf0"), "petals": [Color("ffd23a"), Color("ffffff"), Color("ffb03a")], "roof": Color("b4583a"), "roof_band": Color("9c4a31"), "banner": &"banner_red", "cloth": Color("c98f2a"), "thread": Color("fff4d8"), "emblem": &"goose", "rug": Color("3f6a3a"), "sky_top": Color("13203a"), "sky_horizon": Color("4f6c7c"), "hills": Color("16261f"),
		"clouds": 0.75, "stars": 0.35, "storm": true, "moonlight": Color("b4cfd8"), "moonlight_energy": 0.75, "ambient": Color("7f9a94"),
		"flame": Color("ffb765"), "fog": Color("4a6262"), "fog_density": 0.012, "weather": T.DRIZZLE, "motes": M.FEATHERS,
		"stone": Color("e6e4cc"), "wood": Color("ead9b8"), "grass": Color("6b8a3c") },
	# Pirinç ve bakır; gece bile altın gibi.
	{ "id": &"clock_tower", "trees": [&"tree_hourglass", &"tree_clock"], "door": &"gears", "stain": Color("8a5a3c", 0.8), "well": &"well_gears", "gargoyle": &"gargoyle_gears", "steps": [&"step_gears", &"step_gears_b"], "hedges": [&"hedge_gears"], "rail": &"gears", "trinkets": [&"cuckoo", &"wooden_gears"], "pillar": &"pipes", "pillar_above": &"pipes", "litter": L.COG, "hanging": H.CLOCK_WEIGHT, "peeper": P.OWL, "flyer": F.GULL, "flyer_color": Color("d8963a"), "fireflies": Color("ffc04d"), "bloom": B.TULIP, "petals": [Color("ffb84a"), Color("fff0c0"), Color("e8743a")], "roof": Color("3e9a8c"), "roof_band": Color("33837a"), "banner": &"banner_triple_red", "cloth": Color("1f6f6c"), "thread": Color("ffcf6a"), "emblem": &"clock", "sky_top": Color("1a1430"), "sky_horizon": Color("7a5a6c"), "hills": Color("21182c"),
		"moon": Color("ffe6a8"), "clouds": 0.5, "moonlight": Color("c9b6ff"), "ambient": Color("8c7a9c"),
		"flame": Color("ffc04d"), "flame_energy": 1.1, "fog": Color("5a4658"), "motes": M.BRASS,
		"stone": Color("f2dcb4"), "wood": Color("ffd9a0"), "grass": Color("6d8048") },
	# Mor alacakaranlık, solgun mumlar.
	{ "id": &"portrait_house", "trees": [&"tree_gnarled"], "canopy": Color("8c70c8"), "door": &"bat", "stain": Color("e09648", 0.85), "well": &"well_bat", "gargoyle": &"gargoyle_bat", "steps": [&"step_bat", &"step_bat_b"], "hedges": [&"hedge_bat"], "rail": &"bat", "trinkets": [&"palette", &"smock"], "litter": L.PAGE, "hanging": H.RAGS, "webs": 0.9, "peeper": P.BAT, "eyes": Color("e2c8ff"), "fireflies": Color("c4a6ff"), "bloom": B.MUSHROOM, "petals": [Color("b79cff"), Color("8f6ee0"), Color("e0ccff")], "bloom_glow": 0.35, "roof": Color("5f4396"), "roof_band": Color("4f367f"), "banner": &"banner_red", "cloth": Color("5a3f9a"), "thread": Color("f0c860"), "emblem": &"eye", "sky_top": Color("120a26"), "sky_horizon": Color("4a3570"), "hills": Color("150f26"),
		"moon": Color("e9dcff"), "clouds": 0.6, "stars": 0.5, "storm": true, "moonlight": Color("b59dff"), "moonlight_energy": 1.0,
		"ambient": Color("7a6cb0"), "ambient_energy": 0.52, "flame": Color("ffc98a"), "flame_energy": 0.85,
		"alarm": Color("ff5c8a"), "fog": Color("3c2f60"), "fog_density": 0.012, "weather": T.MIST, "motes": M.WISPS,
		"stone": Color("d9cdf0"), "wood": Color("d8b8c4"), "grass": Color("6f8a86") },
	# Kadife kırmızısı, sahne ışığı.
	{ "id": &"opera_castle", "trees": [&"tree_blossom"], "canopy": Color("f08ab4"), "door": &"lyre", "stain": Color("cdb89a", 0.8), "well": &"well_lyre", "gargoyle": &"gargoyle_lyre", "steps": [&"step_lyre", &"step_lyre_b"], "hedges": [&"hedge_lyre"], "rail": &"lyre", "trinkets": [&"slippers", &"fan"], "litter": L.PAGE, "hanging": H.SANDBAG, "webs": 0.2, "peeper": P.RABBIT, "flyer": F.GULL, "flyer_color": Color("f4e4ea"), "fireflies": Color("ff9ac0"), "bloom": B.TULIP, "petals": [Color("d81f4a"), Color("ff7fa0"), Color("a8123a")], "roof": Color("8e2549"), "roof_band": Color("c08a3c"), "banner": &"banner_triple_red", "cloth": Color("c8902c"), "thread": Color("fff0d0"), "emblem": &"note", "rug": Color("6e1f44"), "sky_top": Color("1c0b26"), "sky_horizon": Color("8a3b62"), "hills": Color("260f26"),
		"moon": Color("ffd9e2"), "stars": 1.0, "moonlight": Color("ffb3d0"), "ambient": Color("a8688c"),
		"flame": Color("ffb45c"), "flame_energy": 1.2, "alarm": Color("ff3d5e"), "fog": Color("5a2a48"), "motes": M.PETALS,
		"stone": Color("ffe4dc"), "wood": Color("c8bca8"), "grass": Color("5c7a4c") },
	# Deniz yeşili, nemli mahzen, fener ışığı.
	{ "id": &"pirate_fort", "trees": [&"tree_palm"], "forest": &"tree_far_palm", "canopy": Color("7fa04e"), "door": &"helm", "stain": Color("2f6aa8", 0.9), "well": &"well_helm", "gargoyle": &"gargoyle_helm", "steps": [&"step_helm", &"step_helm_b"], "rail": &"helm", "trinkets": [&"lifebuoy", &"oars"], "pillar": &"net", "fabric": Color("8c3a2c"), "litter": L.STARFISH, "hanging": H.FLOATS, "peeper": P.PIRATE, "flyer": F.GULL, "flyer_color": Color("eef4f2"), "petals": [Color("ff9ab8"), Color("f4f0ff"), Color("c8e0ff")], "roof": Color("3b4751"), "roof_band": Color("2e3942"), "banner": &"banner_red", "cloth": Color("23272f"), "thread": Color("e8e4d4"), "emblem": &"skull", "outside": CastleTheme.Outside.SEA, "sky_top": Color("061a26"), "sky_horizon": Color("2f7a7a"), "hills": Color("08202a"),
		"moon": Color("e2fff0"), "clouds": 0.55, "moonlight": Color("8fe6d8"), "ambient": Color("4f9a98"),
		"flame": Color("ffb04a"), "fog": Color("2a6466"), "fog_density": 0.016, "weather": T.MIST, "motes": M.SALT,
		"stone": Color("c4e0d4"), "wood": Color("d8c4a0"), "grass": Color("7a8c58") },
	# Buz mavisi, kuzey ışıkları, kar.
	{ "id": &"ice_castle", "trees": [&"tree_fir"], "forest": &"tree_far_fir", "canopy": Color("3f7d74"), "door": &"frost", "stain": Color("7cbcec", 0.85), "well": &"well_frost", "gargoyle": &"gargoyle_frost", "rail": &"frost", "trinkets": [&"skis", &"snowshoes"], "pillar": &"scarf", "litter": L.SHARD, "hanging": H.ICICLES, "webs": 0.0, "dirt": Color("f6fbff", 0.9), "peeper": P.OWL, "flyer": F.NONE, "eyes": Color("a8e8ff"), "bloom": B.CRYSTAL, "petals": [Color("cdeaff"), Color("eef8ff"), Color("b4d8f4")], "bloom_glow": 0.20, "roof": Color("ecf6ff"), "roof_band": Color("b4d4ee"), "banner": &"banner_red", "cloth": Color("2f6fb8"), "thread": Color("ffffff"), "emblem": &"snowflake", "rug": Color("9c2f3e"), "sky_top": Color("071a38"), "sky_horizon": Color("5fa8d8"), "hills": Color("a8cdea"),
		"moon": Color("f4fbff"), "clouds": 0.2, "stars": 1.0, "aurora": 1.0, "moonlight": Color("b8e2ff"),
		"moonlight_energy": 1.2, "ambient": Color("86bcec"), "ambient_energy": 0.5, "flame": Color("ffb765"), "flame_energy": 1.45,
		"fog": Color("8abce0"), "fog_density": 0.007, "weather": T.SNOW, "motes": M.FROST, "cold": true,
		"stone": Color("c8e6ff"), "wood": Color("b8cce0"), "grass": Color("e8f4ff"), "saturation": 1.0 },
	# Şeker renkleri, en aydınlık şato.
	{ "id": &"toy_castle", "trees": [&"tree_candy", &"tree_balloon"], "forest": &"tree_far_candy", "door": &"abacus", "stain": Color("e0a0b0", 0.85), "well": &"well_abacus", "gargoyle": &"gargoyle_abacus", "steps": [&"step_abacus", &"step_abacus_b", &"step_abacus_c", &"step_abacus_d"], "hedges": [&"hedge_abacus", &"hedge_abacus_b"], "rail": &"abacus", "trinkets": [&"kite", &"pinwheels"], "pillar": &"candy", "pillar_above": &"candy", "litter": L.BLOCK, "hanging": H.STARS, "webs": 0.0, "peeper": P.RABBIT, "eyes": Color("ff9ae0"), "flyer": F.BALLOON, "fireflies": Color("fff27a"), "bloom": B.TULIP, "petals": [Color("ff5fa2"), Color("ffe14a"), Color("5fc8ff"), Color("ffffff")], "roof": Color("f0609a"), "roof_band": Color("ffe6f0"), "banner": &"banner_triple_red", "cloth": Color("f0609a"), "thread": Color("fff27a"), "emblem": &"teddy", "sky_top": Color("1c1a5e"), "sky_horizon": Color("b46ad0"), "hills": Color("2c2470"),
		"moon": Color("fff07a"), "clouds": 0.4, "stars": 1.0, "moonlight": Color("d0b0ff"), "ambient": Color("b48ce0"),
		"ambient_energy": 0.7, "flame": Color("ffd06a"), "flame_energy": 1.15, "alarm": Color("ff4db8"),
		"fog": Color("7a58b0"), "fog_density": 0.004, "motes": M.CONFETTI, "stone": Color("ffe0f2"), "wood": Color("ffd48a"),
		"grass": Color("5cc46a"), "saturation": 1.25 },
	# Zehir yeşili duman, mor gölge.
	{ "id": &"alchemist_castle", "trees": [&"tree_shroom", &"tree_potion"], "forest": &"tree_far_shroom", "door": &"flasks", "stain": Color("4c9c74", 0.9), "well": &"well_flasks", "gargoyle": &"gargoyle_flasks", "steps": [&"step_flasks", &"step_flasks_b"], "hedges": [&"hedge_flasks"], "rail": &"flasks", "trinkets": [&"moons", &"fungi"], "litter": L.SPLAT, "hanging": H.HERBS, "webs": 0.6, "peeper": P.BAT, "fireflies": Color("a8ff4a"), "eyes": Color("b8ff5a"), "bloom": B.MUSHROOM, "petals": [Color("9dff4a"), Color("c06aff"), Color("5affc0")], "bloom_glow": 0.9, "roof": Color("6b4a9e"), "roof_band": Color("573a86"), "banner": &"banner_red", "cloth": Color("4a8f2c"), "thread": Color("e8ffb0"), "emblem": &"flask", "sky_top": Color("0c1420"), "sky_horizon": Color("4a6a3c"), "hills": Color("101c18"),
		"moon": Color("e4ffb0"), "clouds": 0.8, "stars": 0.3, "moonlight": Color("b8f08c"), "moonlight_energy": 0.7,
		"ambient": Color("8a68d0"), "ambient_energy": 0.7, "flame": Color("c4ea78"), "alarm": Color("ff9a3d"), "fog": Color("4a6a4c"),
		"fog_density": 0.014, "motes": M.BUBBLES, "stone": Color("d2dcc8"), "wood": Color("c8b4d0"), "grass": Color("6a9a3c") },
	# Kor kızılı ve altın; büyük final.
	{ "id": &"dragon_castle", "trees": [&"tree_nest", &"tree_ember"], "forest": &"tree_far_ember", "canopy": Color("c44a20"), "door": &"flames", "stain": Color("403840", 0.85), "well": &"well_flames", "gargoyle": &"gargoyle_flames", "steps": [&"step_flames", &"step_flames_b"], "rail": &"flames", "trinkets": [&"fire_buckets", &"dragon_sign"], "pillar": &"dragon", "pillar_above": &"swag", "fabric": Color("a23a1a"), "litter": L.BONE, "hanging": H.CAGE, "dirt": Color("120a0a", 0.7), "peeper": P.IMP, "flyer": F.DRAKE, "flyer_color": Color("4a1614"), "eyes": Color("ff7a2a"), "bloom": B.COAL, "petals": [Color("ff5a14"), Color("ff3a10")], "bloom_glow": 0.75, "roof": Color("6a2a22"), "roof_band": Color("4d1c1a"), "banner": &"banner_red", "cloth": Color("2a2430"), "thread": Color("ff9a2e"), "emblem": &"flame", "sky_top": Color("1c0a10"), "sky_horizon": Color("b0482a"), "hills": Color("2a0e10"),
		"moon": Color("ffc07a"), "clouds": 0.7, "stars": 0.4, "moonlight": Color("ff9a70"), "moonlight_energy": 0.85,
		"ambient": Color("a47298"), "ambient_energy": 0.95, "flame": Color("ffa65c"), "flame_energy": 1.7, "alarm": Color("ff2e1a"),
		"fog": Color("6a2a1e"), "fog_density": 0.007, "weather": T.EMBERS, "motes": M.EMBERS, "stone": Color("f0d6cc"),
		"wood": Color("dcae96"), "grass": Color("7a5a3a"), "contrast": 1.1 },
]

## Günün teması; son şatodan sonra son tema kalır.
## Hırsızların üssü: iki soygunun arasında, güneş batarken, kırın ortasında. Şatoların gecesinden sıcak ve aydınlıktır.
const HIDEOUT := { "id": &"hideout", "trees": [&"tree_apple", &"tree_b"], "steps": [&"step_goose", &"step_goose_b"], "sky_top": Color("2c3a72"), "sky_horizon": Color("f0a066"), "hills": Color("8a6c78"), "moon": Color("ffe9bd"),
	"clouds": 0.55, "stars": 0.35, "moonlight": Color("ffc58c"), "moonlight_energy": 1.25, "ambient": Color("b89c9c"), "ambient_energy": 0.7,
	"flame": Color("ffb060"), "flame_energy": 1.3, "fog": Color("c79a86"), "fog_density": 0.003,
	"stone": Color("f6e7cf"), "wood": Color("f0cfa0"), "grass": Color("6f9446"), "roof": Color("a4523a"), "roof_band": Color("8c4431"),
	"litter": L.PAGE, "hanging": H.GARLIC, "webs": 0.45, "fireflies": Color("ffe27a"), "flyer": F.BAT,
	"cloth": Color("394a7c"), "thread": Color("f6dfa6"), "emblem": &"mask", "rug": Color("8a3b38"),
	"petals": [Color("ffffff"), Color("ffd84a"), Color("ff9a6a")] }

static func for_day(day: int) -> CastleTheme:
	var theme := CastleTheme.new()
	var values := HIDEOUT if day == Castles.HIDEOUT else LIST[clampi(day, 1, LIST.size()) - 1]
	for field: String in values:
		if values[field] is Array:
			(theme.get(field) as Array).assign(values[field])
		else:
			theme.set(field, values[field])
	return theme
