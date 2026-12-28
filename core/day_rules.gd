class_name DayRules
extends RefCounted
## Gün ve hedef hesapları.

## Günün hedef değeri, 10'a yuvarlanmış. İlk gün 1.
static func quota(day: int) -> int:
	return roundi(Tuning.QUOTA_FIRST_DAY * pow(Tuning.QUOTA_GROWTH, day - 1) / 10.0) * 10
