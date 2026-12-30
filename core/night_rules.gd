class_name NightRules
extends RefCounted
## Gecenin sürprizi: bazı gecelerde ışıklar kesilir, sahibin misafiri gelir ya da kedi yavrulamış olur.
## Hepsi gecenin sayısından (EventBus.night_rolled) çıkar; her makine aynı sonucu kendisi bulur, ağdan başka şey geçmez.
## Sayı 0 ise sürpriz yoktur. Hiçbir sürpriz kimsenin boyunu değiştirmez.

const NONE := &""
const BLACKOUT := &"blackout"
const GUEST := &"guest"
const KITTENS := &"kittens"

## O şatoda olabilecekler. Yavru kedi, kedisi olan şatoda olur.
static func possible(day: int) -> Array[StringName]:
	var out: Array[StringName] = [BLACKOUT, GUEST]
	if &"cat" in Castles.obstacles(day):
		out.append(KITTENS)
	return out

static func surprise(night_seed: int, day: int) -> StringName:
	if night_seed == 0 or day == Castles.HIDEOUT:
		return NONE
	var dice := _dice(night_seed, "surprise")
	if dice.randf() >= CastleTuning.NIGHT_SURPRISE_CHANCE:
		return NONE
	var options := possible(day)
	return options[dice.randi_range(0, options.size() - 1)]

## Işıkların sönük olduğu aralıklar: (başlangıç, bitiş), soygunun başından beri geçen saniye.
static func blackouts(night_seed: int, day: int) -> Array[Vector2]:
	if surprise(night_seed, day) != BLACKOUT:
		return []
	var dice := _dice(night_seed, "blackout")
	var first := dice.randf_range(CastleTuning.BLACKOUT_FIRST[0], CastleTuning.BLACKOUT_FIRST[1])
	var second := first + CastleTuning.BLACKOUT_TIME + dice.randf_range(CastleTuning.BLACKOUT_GAP[0], CastleTuning.BLACKOUT_GAP[1])
	return [Vector2(first, first + CastleTuning.BLACKOUT_TIME), Vector2(second, second + CastleTuning.BLACKOUT_TIME)]

## Sahibin kendiliğinden kalkıp odaları dolaşacağı anlar, soygunun başından beri geçen saniye. Sürprizden bağımsızdır.
static func strolls(night_seed: int, day: int) -> Array[float]:
	var out: Array[float] = []
	if night_seed == 0 or day == Castles.HIDEOUT:
		return out
	var dice := _dice(night_seed, "stroll")
	var at := dice.randf_range(CastleTuning.STROLL_FIRST[0], CastleTuning.STROLL_FIRST[1])
	for i in CastleTuning.STROLLS[DayRules.chapter(day)]:
		out.append(at)
		at += dice.randf_range(CastleTuning.STROLL_GAP[0], CastleTuning.STROLL_GAP[1])
	return out

static func is_dark(night_seed: int, day: int, elapsed: float) -> bool:
	return blackouts(night_seed, day).any(func(cut: Vector2) -> bool: return elapsed >= cut.x and elapsed < cut.y)

## Her soru kendi zarını atar; aynı sayıyı kullanan öteki işlerin (ganimet) sonucuna bağlı kalmaz.
static func _dice(night_seed: int, what: String) -> RandomNumberGenerator:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([night_seed, what])
	return dice
