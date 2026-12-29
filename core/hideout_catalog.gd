class_name HideoutCatalog
extends RefCounted
## Üste satılanlar ve fiyatları. Tasarımı: docs/us.md. Fiyatlar varsayımdır [V].
## Yalnızca oyunda işleyen şeyler yazılır: buraya eklenen satır tezgâhta ya da rafta görünür.
## Hiçbiri boy vermez [E], hedefi ya da süreyi değiştirmez.

## Kalıcı geliştirmeler: her basamağın fiyatı.
const UPGRADES: Dictionary[StringName, Array] = {
	&"felt_soles": [300, 900, 2200],
	&"tool_rack": [350, 1100, 2400],
	&"carry_strap": [400, 1200],
	&"snow_chain": [1500],
}
## Geceye götürülen, kullandıkça biten aletler. Etiketler şatolardaki araçlarla aynıdır.
const TOOLS: Dictionary[StringName, int] = {
	&"milk": 40, &"corn": 40, &"biscuit": 60, &"cloth": 60, &"fish": 80, &"wet_rag": 80,
}

## Özel eşya -> bulunduğu şato. Hedefi tutan gecede arabaya konunca üssün olur, bir daha kaybolmaz.
const TREASURES: Dictionary[StringName, int] = {
	&"invitation": 2, &"pirate_map": 4, &"dragon_key_1": 7, &"dragon_key_2": 8, &"dragon_key_3": 9,
}
## Şato -> kapısının istedikleri: özel eşyalar ya da geliştirmeler.
const ENTRY: Dictionary[int, Array] = {
	4: [&"invitation"], 6: [&"pirate_map"], 7: [&"snow_chain"],
	10: [&"dragon_key_1", &"dragon_key_2", &"dragon_key_3"],
}

## tool_rack basamağına göre bir geceye götürülebilen alet sayısı.
const TOOL_SLOTS := [2, 3, 4, 5]
## felt_soles basamağına göre adım sesinin çarpanı. Konuşma ve düşen eşya değişmez.
const SOLES_STEP_NOISE := [1.0, 0.9, 0.8, 0.7]
## Kaybedilen gecede kasadan giden kefalet.
const BAIL_SHARE := 0.2
## carry_strap basamağına göre büyük eşyanın yavaşlatmasından kalan pay.
const STRAP_SLOWDOWN := [1.0, 0.75, 0.5]


static func max_level(id: StringName) -> int:
	return UPGRADES[id].size() if UPGRADES.has(id) else 0


## Sıradaki basamağın fiyatı; satılmıyorsa ya da hepsi alındıysa 0.
static func upgrade_price(id: StringName, level: int) -> int:
	return UPGRADES[id][level] if level < max_level(id) else 0
