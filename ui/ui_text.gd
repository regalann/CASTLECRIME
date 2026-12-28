class_name UiText
extends RefCounted
## Sayıların ve eşya adlarının ekrandaki yazılışı.

static func _turkish() -> bool:
	return TranslationServer.get_locale().begins_with("tr")


## 1.85 -> "1,85"; İngilizcede nokta.
static func metres(height: float) -> String:
	var text := "%.2f" % height
	return text.replace(".", ",") if _turkish() else text


## 7450 -> "7.450"; İngilizcede virgül.
static func money(value: int) -> String:
	var digits := str(value)
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += "." if _turkish() else ","
		out += digits[i]
	return out


## Çevirisi olmayan yeni bir etiket ekranda ham anahtar olarak görünmesin: ITEM_GOLD_BAR -> "GOLD BAR".
static func title(key: StringName) -> String:
	var text := String(TranslationServer.translate(key))
	if text != String(key):
		return text
	return text.trim_prefix("ITEM_").trim_prefix("HIDE_").trim_prefix("OBSTACLE_").trim_prefix("CASTLE_").replace("_", " ")
