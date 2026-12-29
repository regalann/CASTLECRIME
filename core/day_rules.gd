class_name DayRules
extends RefCounted
## Gün ve hedef hesapları.

## Günün hedef değeri, 10'a yuvarlanmış. İlk gün 1. Kişi sayısı azaldıkça hedef düşer.
static func quota(day: int, players := Tuning.MAX_PLAYERS) -> int:
	var share: float = CastleTuning.QUOTA_BY_PLAYERS[clampi(players, 1, Tuning.MAX_PLAYERS) - 1]
	return roundi(Tuning.QUOTA_FIRST_DAY * pow(Tuning.QUOTA_GROWTH, day - 1) * share / 10.0) * 10

## O şatoda soygunun süresi, sn. Bölümler Castles.CHAPTER_STARTS'tadır.
static func heist_time(day: int) -> float:
	var chapter := Castles.CHAPTER_STARTS.filter(func(start: int) -> bool: return start <= day).size() - 1
	return Tuning.HEIST_TIME - maxi(chapter, 0) * CastleTuning.HEIST_TIME_CUT
