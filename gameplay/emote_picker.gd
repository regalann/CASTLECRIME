class_name EmotePicker
extends RefCounted
## Emote çarkının seçimi. Tuş basılı tutulunca açılır, fare ya da sağ çubuk dilimi seçer, bırakınca ya da
## tıklayınca seçilen yapılır. Kısa dokunuş çarkı açmaz, son yapılanı tekrarlar.
## Fare yakalanmışken seçimi gittiği yön, kâğıt masasındaki gibi serbestken üstünde durduğu yer yapar.
## Çizimi göstergelerindir: her değişiklik EventBus.emote_wheel_changed ile duyurulur.

const OPEN_AFTER := 0.2   # sn, bundan kısa basış dokunuştur
const REACH := 110.0      # piksel, imleç çarkın ortasından en çok bu kadar uzaklaşır
const CENTER := 0.35      # REACH'e oranı; ortadaki boşlukta hiçbir dilim seçili değildir, bırakan vazgeçer
const STICK_PUSH := 0.5   # sağ çubuk bu kadar itilince seçer; bırakılınca seçim kalır
const HOLE := 0.07        # ekranın boyuna oranı; serbest imleç çarkın ortasına bundan yakınken seçim yoktur

enum State { IDLE, PRESSED, OPEN, DONE }  # DONE: tıklayıp seçti, tuş hâlâ basılı

var state := State.IDLE
var pick := -1
var _held := 0.0
var _aim := Vector2.ZERO  # ortadan uzaklık, en çok 1; x sağa, y aşağı
var _last := Emotes.ALL[0]

func press() -> void:
	state = State.PRESSED
	_held = 0.0

func hold(delta: float) -> void:
	_held += delta
	if state == State.PRESSED and _held >= OPEN_AFTER:
		state = State.OPEN
		_aim = Vector2.ZERO
		pick = -1
		EventBus.emote_wheel_changed.emit(true, pick)

## Tuş bırakıldı. Yapılacak hareketi döndürür; vazgeçtiyse boştur.
func release() -> StringName:
	var chosen := _last if state == State.PRESSED else _picked()
	_close(State.IDLE)
	return _remember(chosen)

## Çark açıkken tıkladı. Tuş bırakılana kadar yeniden açılmaz.
func click() -> StringName:
	var chosen := _picked()
	_close(State.DONE)
	return _remember(chosen)

func cancel() -> void:
	_close(State.IDLE)

func is_open() -> bool:
	return state == State.OPEN

## Fare bu kadar piksel oynadı.
func move(by: Vector2) -> void:
	_point((_aim + by / REACH).limit_length())

## Serbest imleç, çarkın ortasından bu kadar uzakta; ekranın boyuna oranı.
func point_at(offset: Vector2) -> void:
	_point((offset * CENTER / HOLE).limit_length())

func push_stick(stick: Vector2) -> void:
	if stick.length() >= STICK_PUSH:
		_point(stick.normalized())

## Yönün düştüğü dilim. 0 numaranın ortası yukarı bakar, sıra saat yönündedir.
static func slice_at(aim: Vector2) -> int:
	if aim.length() < CENTER:
		return -1
	var count := Emotes.ALL.size()
	return posmod(roundi(atan2(aim.x, -aim.y) / TAU * count), count)

func _point(aim: Vector2) -> void:
	_aim = aim
	var now := slice_at(aim)
	if is_open() and now != pick:
		pick = now
		EventBus.emote_wheel_changed.emit(true, pick)

func _picked() -> StringName:
	return Emotes.ALL[pick] if is_open() and pick >= 0 else &""

func _remember(chosen: StringName) -> StringName:
	if chosen:
		_last = chosen
	return chosen

func _close(next: State) -> void:
	var was_open := is_open()
	state = next
	pick = -1
	if was_open:
		EventBus.emote_wheel_changed.emit(false, pick)
