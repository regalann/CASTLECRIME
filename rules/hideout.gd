class_name Hideout
extends RefCounted
## Ekibin üssü: kasa, kalıcı geliştirmeler, geceye alınan aletler. Yalnızca host'ta tutulur, sinyal yaymaz;
## onu GameDirector yapar. Tasarımı: docs/us.md.

var money := 0
## Geliştirme -> alınan basamak sayısı. Hiç alınmamış olan yazmaz.
var upgrades: Dictionary[StringName, int] = {}
## Şatolardan getirilen özel eşyalar; hiç kaybolmaz.
var treasures: Array[StringName] = []
## Geceye götürülen aletler; aynısından birkaç tane olabilir.
var tools: Array[StringName] = []


func level(id: StringName) -> int:
	return upgrades.get(id, 0)


func owns(tag: StringName) -> bool:
	return treasures.has(tag) or level(tag) > 0


## O şatonun kapısının istediği ama üste olmayanlar.
func missing_for(day: int) -> Array:
	return HideoutCatalog.ENTRY.get(day, []).filter(func(tag: StringName) -> bool: return not owns(tag))


func tool_slots() -> int:
	return HideoutCatalog.TOOL_SLOTS[level(&"tool_rack")]


func buy_upgrade(id: StringName) -> bool:
	if not _pay(HideoutCatalog.upgrade_price(id, level(id))):
		return false
	upgrades[id] = level(id) + 1
	return true


func take_tool(tag: StringName) -> bool:
	if tools.size() >= tool_slots() or not _pay(HideoutCatalog.TOOLS.get(tag, 0)):
		return false
	tools.append(tag)
	return true


## Yola çıkmadan rafa geri konan aletin parası geri gelir.
func return_tool(tag: StringName) -> bool:
	if not spend_tool(tag):
		return false
	money += HideoutCatalog.TOOLS[tag]
	return true


## Şatoda kullanılan alet bir daha gelmez.
func spend_tool(tag: StringName) -> bool:
	var at := tools.find(tag)
	if at < 0:
		return false
	tools.remove_at(at)
	return true


## Hedefi aşan ganimet kasaya, bulunan özel eşyalar üsse girer; kullanılmayan aletler ertesi geceye kalır.
func win_night(surplus: int, found: Array[StringName] = []) -> void:
	money += surplus
	treasures.append_array(found)


## Götürülen aletler gider, kasadan kefalet ödenir; geliştirmeler ve özel eşyalar kalır.
func lose_night() -> void:
	tools.clear()
	money -= int(money * HideoutCatalog.BAIL_SHARE)


func to_dict() -> Dictionary:
	return { "money": money, "upgrades": upgrades.duplicate(), "tools": tools.duplicate(),
			"treasures": treasures.duplicate() }


## Kayıttan okur. Artık satılmayan şeyler ve bozuk alanlar atlanır; üs yüzünden oyuncunun günü kaybolmasın.
static func from_dict(data: Dictionary) -> Hideout:
	var h := Hideout.new()
	h.money = maxi(_number(data.get("money")), 0)
	if data.get("upgrades") is Dictionary:
		for id: StringName in HideoutCatalog.UPGRADES:
			var level_now := clampi(_number(data.upgrades.get(id)), 0, HideoutCatalog.max_level(id))
			if level_now > 0:
				h.upgrades[id] = level_now
	if data.get("tools") is Array:
		for tag: Variant in data.tools:
			if (tag is String or tag is StringName) and HideoutCatalog.TOOLS.has(StringName(tag)) \
					and h.tools.size() < h.tool_slots():
				h.tools.append(StringName(tag))
	if data.get("treasures") is Array:
		h.treasures.assign(HideoutCatalog.TREASURES.keys().filter(
				func(tag: StringName) -> bool: return data.treasures.has(String(tag)) or data.treasures.has(tag)))
	return h


## JSON sayıları float olarak okunur.
static func _number(value: Variant) -> int:
	return int(value) if value is float or value is int else 0


func _pay(price: int) -> bool:
	if price <= 0 or price > money:
		return false
	money -= price
	return true
