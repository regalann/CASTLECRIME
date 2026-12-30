class_name OwnerFace
extends Control
## Gürültü sayacı. Şato sahibi üst katta uyur: gürültü arttıkça kulakları uzar, göz kapakları aralanır.
## Kulak ucu iki yandaki çıngırağa değince uyanır. Bir kez uyandırılan sahip tek gözü aralık uyur; uykusu kaçanın
## gözleri bir daha kapanmaz. Kendiliğinden kalkıp gezinirken gözleri mahmur, kulakları gürültü kadar uzundur.
## Kafasına bir şey yiyince sersemler: başında yıldızlar döner, ayılmasına kalan saniye altında yazar.

const EAR_MIN := 20.0
const EAR_MAX := 250.0
const _MUMBLES: Array[StringName] = [&"OWNER_SNORE", &"OWNER_STIR", &"OWNER_WHO"]
## Uykusu hafifledikçe aralık kalan gözün açıklığı.
const _PEEK: Array[float] = [0.0, 0.34, 0.5]
## Sersemken başının çevresinde dönen her yıldız bu kadar saniyedir; ayıldıkça söner.
const STAR_SECONDS := 2.0

var _noise := 0.0
var _state := EventBus.OwnerState.SLEEPING
var _searching_for := 0.0
var _deaf := false   # çan veya horlama: gürültü sayılmıyor
var _wakings := 0    # bu gece kaç kez uyandırıldı
var _sleepless := false  # bu gece bir daha yatmayacak
var _daze := 0.0     # ayılmasına kalan saniye
var _daze_whole := 1.0
var _time := 0.0
var _ear := Springs.new(1, EAR_MIN)
var _lid := Springs.new(1, 0.0)    # 0 kapalı, 1 açık
var _ajar := 0.0                   # tek gözün aralığı
var _text := StretchStyle.small()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	material = StretchType.material()
	_ear.stiffness = 120.0
	_ear.damping = 13.0
	EventBus.noise_meter_changed.connect(_on_noise)
	EventBus.owner_state_changed.connect(_on_state)
	EventBus.noise_mask_changed.connect(func(active: bool) -> void: _deaf = active)
	EventBus.owner_sleep_changed.connect(func(wakings: int) -> void: _wakings = wakings)
	EventBus.owner_sleepless.connect(func() -> void: _sleepless = true)
	EventBus.owner_dazed.connect(_on_dazed)
	EventBus.phase_changed.connect(func(_phase: EventBus.Phase, _day: int) -> void:
		_deaf = false
		_wakings = 0
		_sleepless = false
		_on_state(EventBus.OwnerState.SLEEPING))


## 0 uyuyor, 1 uyandı.
func openness() -> float:
	return _lid.goal[0]


func ear_length() -> float:
	return _ear.goal[0]


## Uyurken aralık kalan gözün açıklığı; derin uykuda 0.
func peek() -> float:
	return 0.0 if _awake() or _deaf else _PEEK[mini(_wakings, _PEEK.size() - 1)]


## Ayılmasına kalan saniye; sersem değilse 0.
func daze_left() -> float:
	return _daze


func _on_dazed(seconds: float) -> void:
	_daze = seconds
	_daze_whole = maxf(seconds, 0.1)
	_aim()


func _on_noise(value: float) -> void:
	_noise = clampf(value / Tuning.METER_MAX, 0.0, 1.0)
	_aim()


func _on_state(state: EventBus.OwnerState) -> void:
	_state = state
	_searching_for = 0.0
	if state != EventBus.OwnerState.SEARCHING:
		_daze = 0.0   # sersemken yalnızca arama durumunda kalır
	_aim()


func _aim() -> void:
	_ear.goal[0] = lerpf(EAR_MIN, EAR_MAX, _noise)
	if _daze > 0.0:
		_lid.goal[0] = 0.8
		return
	match _state:
		EventBus.OwnerState.SLEEPING:
			# İlk yarıda kapak neredeyse kıpırdamaz, sonra hızla aralanır.
			_lid.goal[0] = 1.0 if _noise >= 1.0 else _noise * _noise * 0.62
		EventBus.OwnerState.RETURNING:
			_lid.goal[0] = 0.32
		_:
			_lid.goal[0] = 1.0


func _awake() -> bool:
	return _state != EventBus.OwnerState.SLEEPING or _noise >= 1.0


func _process(delta: float) -> void:
	if _daze > 0.0:
		_daze = maxf(_daze - delta, 0.0)
		if _daze == 0.0:
			_aim()
	if not is_visible_in_tree():
		return
	_time += delta
	if _state == EventBus.OwnerState.SEARCHING and _daze <= 0.0:
		if not _sleepless:
			_searching_for += delta
		# Aradıkça uykusu gelir; kapağın inişi aramanın ne kadar sürdüğünü gösterir.
		_lid.goal[0] = lerpf(1.0, 0.55, clampf(_searching_for / Tuning.OWNER_SEARCH_TIME, 0.0, 1.0))
	_ajar = move_toward(_ajar, peek(), delta)
	_ear.step(delta)
	_lid.step(delta)
	queue_redraw()


func _draw() -> void:
	var calm := UiSettings.reduce_motion
	var x := size.x * 0.5
	var breath := 0.0 if calm else sin(_time * 1.9)
	var chasing := _state == EventBus.OwnerState.CHASING
	var shake := Vector2.ZERO
	if chasing and not calm:
		shake = Vector2(sin(_time * 47.0), cos(_time * 39.0)) * 2.5
	var dazed := _daze > 0.0
	if dazed and not calm:
		shake = Vector2(sin(_time * 2.6) * 7.0, absf(sin(_time * 2.6)) * -3.0)
	var c := Vector2(x, 84.0 + (breath * 1.6 if not _awake() else 0.0)) + shake
	var ink := Ink.new(4.0)

	_draw_bells(ink, x)
	if dazed:
		_draw_stars(ink, c, false)
	for side: float in [-1.0, 1.0]:
		var tremble := 0.0
		if _noise > 0.55 and not calm:
			tremble = sin(_time * 31.0 + side) * 3.0 * (_noise - 0.5)
		var root := c.x + side * 44.0
		var tip := c.x + side * (44.0 + maxf(_ear.value[0], 8.0))
		var drop := c.y - 4.0 + tremble
		if _deaf:
			tip = lerpf(root, tip, 0.8)
		var sag := 30.0 if dazed else 0.0   # sersemken duymaz, kulakları sarkar
		var skin := UiPalette.SKIN.lerp(UiPalette.ALARM, clampf((_noise - 0.7) * 1.6, 0.0, 0.55))
		ink.shape([Vector2(root, drop - 18), Vector2(lerpf(root, tip, 0.55), drop - 22 + sag * 0.3), Vector2(tip, drop - 9 + sag),
			Vector2(tip + side * 7.0, drop + sag), Vector2(tip, drop + 8 + sag), Vector2(lerpf(root, tip, 0.4), drop + 17 + sag * 0.4), Vector2(root, drop + 19)], skin)
		ink.shape([Vector2(root, drop - 8), Vector2(lerpf(root, tip, 0.6), drop - 11 + sag * 0.45), Vector2(lerpf(root, tip, 0.94), drop - 1 + sag),
			Vector2(lerpf(root, tip, 0.5), drop + 8 + sag * 0.5), Vector2(root, drop + 9)], skin.darkened(0.2), false)
		if _deaf:
			# Kulağa tıkanmış pamuk
			ink.disc(Vector2(root + side * 8.0, drop), Vector2(17, 15), UiPalette.WHITE, 7)
			ink.disc(Vector2(root + side * 22.0, drop - 7), Vector2(11, 10), UiPalette.WHITE, 7)

	# Yüz
	ink.box(Rect2(c.x - 46, c.y - 44, 92, 92), UiPalette.SKIN, 18.0)
	_draw_eyes(ink, c, breath, chasing)
	if _awake():
		var gape := 13.0 if chasing else 7.0
		ink.disc(c + Vector2(0, 39), Vector2(15, gape), UiPalette.SHOE, 8, false)
	if dazed:
		ink.box(Rect2(c.x + 1, c.y + 38, 13, 21), UiPalette.CREW[0].lightened(0.25), 5.0)
	var puff := 0.0 if _awake() else maxf(breath, 0.0) * 5.0
	for side: float in [-1.0, 1.0]:
		ink.shape([c + Vector2(0, 17), c + Vector2(side * 24, 19 - puff), c + Vector2(side * 45, 13 - puff * 1.6),
			c + Vector2(side * 38, 31 - puff), c + Vector2(side * 16, 34), c + Vector2(0, 28)], UiPalette.WHITE)
	ink.disc(c + Vector2(0, 14), Vector2(14, 11), UiPalette.SKIN_DARK.lerp(UiPalette.ALARM, 0.35), 8)

	# Takke: uyurken sarkar, uyanınca dikilir; sersemken ayıldıkça doğrulur
	var up := 1.0 - _daze / _daze_whole if dazed else clampf(_lid.value[0], 0.0, 1.0)
	var tail := c + Vector2(78, -38).lerp(Vector2(26, -96), up) + Vector2(0, breath * 2.0)
	var mid := c + Vector2(44, -78).lerp(Vector2(10, -84), up)
	ink.shape([c + Vector2(-44, -38), c + Vector2(-34, -66), c + Vector2(4, -80), mid, c + Vector2(44, -38)], UiPalette.NIGHTCAP)
	ink.shape([mid + Vector2(-14, 0), mid + Vector2(8, -4), tail + Vector2(4, 0), tail + Vector2(-6, 6), mid + Vector2(-2, 26)], UiPalette.NIGHTCAP)
	ink.disc(tail, Vector2(11, 11), UiPalette.WHITE, 7)
	ink.box(Rect2(c.x - 52, c.y - 48, 104, 19), UiPalette.WHITE, 6.0)
	ink.flush(self)
	if dazed:
		_draw_stars(ink, c, true)
		ink.flush(self)
	_draw_mumble(c, breath)


## Takkenin çevresinde dönen yıldızlar; yarısı başın arkasından geçer.
func _draw_stars(ink: Ink, c: Vector2, front: bool) -> void:
	var most := ceili(_daze_whole / STAR_SECONDS)
	var turn := 0.4 if UiSettings.reduce_motion else _time * 2.4
	for i in ceili(_daze / STAR_SECONDS):
		var angle := turn + TAU * i / maxi(most, 3)
		if (sin(angle) > 0.0) != front:
			continue
		var at := c + Vector2(cos(angle) * 92.0, -40.0 + sin(angle) * 15.0)
		var r := 13.0 + sin(angle) * 3.0
		for way: Vector2 in [Vector2(1.0, 0.36), Vector2(0.36, 1.0)]:
			ink.shape([at + Vector2(0, -r * way.y), at + Vector2(r * way.x, 0), at + Vector2(0, r * way.y), at + Vector2(-r * way.x, 0)],
				UiPalette.GOLD)


func _draw_bells(ink: Ink, x: float) -> void:
	for side: float in [-1.0, 1.0]:
		var ringing := _noise >= 1.0 and not UiSettings.reduce_motion
		var swing := sin(_time * 22.0) * 9.0 if ringing else 0.0
		var at := Vector2(x + side * (44.0 + EAR_MAX + 22.0) + swing, 66.0)
		ink.shape([Vector2(at.x - swing - 1.5, -10), Vector2(at.x - swing + 1.5, -10), at + Vector2(1.5, 0), at + Vector2(-1.5, 0)],
			UiPalette.CREAM_DIM)
		ink.disc(at + Vector2(-swing * 0.3, 29), Vector2(6, 6), UiPalette.GOLD_DARK, 6)
		ink.shape([at + Vector2(-6, 0), at + Vector2(6, 0), at + Vector2(11, 18), at + Vector2(16, 26), at + Vector2(-16, 26),
			at + Vector2(-11, 18)], UiPalette.ALARM if _noise >= 1.0 else UiPalette.GOLD)


func _draw_eyes(ink: Ink, c: Vector2, breath: float, chasing: bool) -> void:
	var open := clampf(_lid.value[0], 0.0, 1.0)
	var gaze := Vector2.ZERO
	if _state == EventBus.OwnerState.SEARCHING:
		gaze = Vector2(sin(_time * 2.1) * 8.0, 2.0)
	elif _state == EventBus.OwnerState.RETURNING:
		gaze = Vector2(0, 5)
	var lid := open
	var dazed := _daze > 0.0
	for side: float in [-1.0, 1.0]:
		open = maxf(lid, _ajar) if side > 0.0 else lid
		if dazed:
			# Gözler ayrı ayrı döner; hareket azaltıldıysa şaşı bakar
			open = lid * (0.62 if side < 0.0 else 1.0)
			gaze = Vector2(-side * 7.0, 3.0) if UiSettings.reduce_motion else Vector2.from_angle(_time * 5.0 * side + side) * 7.0
		var eye := c + Vector2(side * 20, -9)
		var radius := Vector2(15, 17)
		if open > 0.03:
			ink.disc(eye, radius, UiPalette.WHITE, 8, false)
			ink.disc(eye + gaze, Vector2(5, 6) if chasing or dazed else Vector2(7, 8), UiPalette.INK, 6, false)
		# Kapak: üstten iner, alt kenarı kirpik çizgisidir
		var lash := eye.y - radius.y + radius.y * 2.0 * (1.0 - open)
		if open < 0.98:
			ink.shape([Vector2(eye.x - 16, eye.y - 19), Vector2(eye.x + 16, eye.y - 19), Vector2(eye.x + 16, lash),
				Vector2(eye.x - 16, lash)], UiPalette.SKIN, false)
			ink.box(Rect2(eye.x - 16, lash - 2.5, 32, 5), UiPalette.INK, 0.0, false)
		var brow := -26.0 - open * 5.0 + (breath if not _awake() else 0.0)
		var frown := 9.0 if chasing else (-3.0 if _awake() else 1.0)
		ink.shape([c + Vector2(side * 6, brow + frown), c + Vector2(side * 34, brow - frown * 0.5),
			c + Vector2(side * 34, brow - frown * 0.5 + 7), c + Vector2(side * 6, brow + frown + 7)], UiPalette.WHITE, false)


## Ayaktayken yüzünün altında yazan; bir şey yazmıyorsa boş.
func note() -> String:
	if _daze > 0.0:
		return tr(&"OWNER_DAZED") % ceili(_daze)
	if not _awake():
		return ""
	if _state == EventBus.OwnerState.RETURNING and _noise < 1.0:
		return tr(&"OWNER_STROLL")
	return tr(&"OWNER_SLEEPLESS") if _sleepless else ""


## Sayıklama: horlamadan "Kim o?"ya. Uykusu hafifse sessizken onu söyler. Harflerin boyu gürültüyle uzar.
func _draw_mumble(c: Vector2, breath: float) -> void:
	if note():
		_text.fill = UiPalette.GOLD if _daze > 0.0 or not _sleepless else UiPalette.ALARM
		StretchType.draw_centered(self, StretchType.upper(note()), Vector2(size.x * 0.5, 184.0), 30.0, _text)
	if _awake() or _daze > 0.0:
		return
	var stage := 0 if _noise < 0.35 or _deaf else (1 if _noise < 0.7 else 2)
	var light := stage == 0 and _wakings > 0 and not _deaf
	var text := StretchType.upper(tr(&"OWNER_DEAF" if _deaf else (&"OWNER_LIGHT_SLEEP" if light else _MUMBLES[stage])))
	var heights := PackedFloat32Array()
	for i in text.length():
		var wave := 0.0
		if stage == 0 and not UiSettings.reduce_motion:
			wave = maxf(sin(_time * 1.9 - i * 0.55), -0.4) * 9.0
		heights.append(96.0 + _noise * 18.0 + wave)
	_text.fill = UiPalette.GOLD if light else [UiPalette.CALM, UiPalette.CREAM, UiPalette.GOLD][stage]
	StretchType.draw_centered(self, text, Vector2(c.x, 184.0 + breath), 30.0, _text, heights)
