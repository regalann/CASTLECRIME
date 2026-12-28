class_name DayRules
extends RefCounted
## Gün ve hedef hesapları.

## Günün hedef değeri, 10'a yuvarlanmış. İlk gün 1. Kişi sayısı azaldıkça hedef düşer.
static func quota(day: int, players := Tuning.MAX_PLAYERS) -> int:
	var share: float = CastleTuning.QUOTA_BY_PLAYERS[clampi(players, 1, Tuning.MAX_PLAYERS) - 1]
	return roundi(Tuning.QUOTA_FIRST_DAY * pow(Tuning.QUOTA_GROWTH, day - 1) * share / 10.0) * 10
