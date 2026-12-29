class_name ObstacleMoods
extends RefCounted
## Kedi ve sahip dışındaki canlıların durumuna göre baş üstü işareti. Sayıların anlamı ai/README.md içindedir.
## Taklit sandığın gizli ve kıkırdayan hali bilerek işaretsizdir: ipucu sesidir, işaret yerini ele verirdi.

const M := MoodSign.Mood
const MOODS: Dictionary[StringName, Array] = {
	&"geese": [M.NONE, M.CURIOUS, M.ANGRY, M.SCARED, M.HAPPY, M.NONE],
	&"portrait": [M.NONE, M.CURIOUS, M.ANGRY, M.NONE],
	&"ghost": [M.NONE, M.CURIOUS, M.SCARED, M.HAPPY, M.SCARED],
	&"parrot": [M.NONE, M.CURIOUS, M.ANGRY, M.HAPPY, M.SLEEP],
	&"penguins": [M.NONE, M.HAPPY, M.CURIOUS, M.HAPPY],
	&"soldiers": [M.NONE, M.CURIOUS, M.ANGRY, M.NONE],
	&"mimic": [M.NONE, M.NONE, M.ANGRY, M.NONE],
	&"dragon": [M.NONE, M.SLEEP, M.CURIOUS, M.ANGRY],
	&"guest": [M.NONE, M.HAPPY, M.SCARED, M.SCARED, M.NONE],
	&"kittens": [M.SLEEP, M.HAPPY, M.HAPPY, M.NONE],
}
const SIZE := 0.32         # m
const SIZES: Dictionary[StringName, float] = { &"dragon": 0.9, &"kittens": 0.16 }

static func mood_of(tag: StringName, state: int) -> MoodSign.Mood:
	var moods: Array = MOODS.get(tag, [])
	return moods[state] if state >= 0 and state < moods.size() else M.NONE

static func size_of(tag: StringName) -> float:
	return SIZES.get(tag, SIZE)
