class_name VanDoor
extends Interactable
## Arabanın şoför kapısı. Hedef dolunca herkes buradan günü bitirebilir; soygun başka yerden erken bitirilmez.
## Üste ise ekibi yola çıkarır.
## Yeri kapının dibinde, yerdedir; +Z yüzü arabadan dışarı bakar.

## Hedef dolunca kapının önü aydınlanır: gece avluda nereye gidileceği uzaktan görünsün.
var _lamp := OmniLight3D.new()

func _ready() -> void:
	_lamp.position = Vector3(0.0, 2.3, 0.9)
	_lamp.omni_range = 4.5
	_lamp.light_energy = 2.5
	_lamp.light_color = Color(1.0, 0.82, 0.55)
	add_child(_lamp)

func _process(_delta: float) -> void:
	_lamp.visible = hub.quota_met or hub.in_hideout()

func offer(body: PlayerBody, slack := 0.0) -> InteractOffer:
	var local := to_local(body.global_position)
	if local.z < 0.0 or absf(local.y) > 1.0 or Vector2(local.x, local.z).length() > InteractTuning.DOOR_ARM + slack:
		return null
	# Üstünde ganimet varken gün bitmez, önce onu yükler: cepte unutulan eşya sayılmazdı.
	var loads := hub.items.has_haul(body.peer_id)
	var o := InteractOffer.new(InteractOffer.LOAD, &"VAN") if loads \
			else InteractOffer.new(InteractOffer.DEPART if hub.in_hideout() else InteractOffer.END_DAY, &"VAN_DOOR")
	o.aimed(to_global(Vector3(0.0, 1.2, 0.0)), InteractTuning.AIM_DOOR)
	if loads:
		o.value = hub.items.loot_value(body.peer_id)
	elif not hub.quota_met and not hub.in_hideout():
		o.block(InteractOffer.QUOTA_LEFT)
	else:
		o.hold_time = InteractTuning.END_DAY_TIME
	return o

func perform(peer_id: int) -> void:
	if hub.items.has_haul(peer_id):
		hub.items.load_van(peer_id)
	else:
		EventBus.phase_advance_requested.emit()
