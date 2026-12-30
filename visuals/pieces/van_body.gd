class_name VanBody
extends Node3D
## Kaçış kamyonetinin görünen gövdesi: modelin kopyasıdır. Yüklenince tekerleklerinin üstünde yaylanır, motoru çalışınca
## titrer, arka kapıları gün başında savrulup yanlara yaslanır. Farları gözleridir: dururken uyuklar, kasasına bir şey
## konunca bakar, motoru çalışınca gözünü açar. Çarpışan asıl model yerinden oynamaz, yalnızca görünmez olur.

const FOLDED := deg_to_rad(266.0)         # kapının kapalıdan, yana yaslanmışa dönüşü
const SHIFT := 0.21                       # m, yana yaslanan kapı yan duvarın dışına kayar
const OPENS_AFTER := 1.2                  # sn
const SHIVER := 0.004                     # m, çalışan motorun titretmesi
const SAG := 0.0012                       # her eşya kamyoneti boyunun bu kadarı çökertir
const SAG_MOST := 0.04
const HOLD_LAMP := Vector3(0.0, 2.0, -0.7)
const DIP := 0.05                         # iri bir eşya kamyoneti boyunun bu kadarı ezer
const NOD := 0.022                        # radyan, 1 m arkasına konan iri eşya kıçını bu kadar bastırır
const KICK := 24.0                        # yayı bir birim ezen vuruş
const DRIVER := Vector3(0.42, 0.90, 0.735)    # m, şoförün koltuktaki yeri
## Göz kapaklarının modeldeki yerinden dönüşü (radyan, + aşağı): uyuklarken, sönük farla süzülürken, uyanıkken, kapalıyken.
const DROWSY := 0.12
const SLY := -0.05
const AWAKE := -0.80
const SHUT := 1.10
const LID_SPEED := 9.0
const BLINK := 0.11                       # sn, kapağın kapalı durduğu
const BLINKS := Vector2(1.6, 5.5)         # sn, iki kırpma arası
const STARTLED := 0.9                     # sn, yük binince gözü açık kalır

## Yaylanan her şey bunun altındadır; tekerlekler yerde kalır.
var rig := Node3D.new()
var haul := VanHaul.new()
var lights := VanLights.new()
var running := false
## Farları sönük, sessizce süzülüyor.
var sneaking := false
var wheels: Array[Node3D] = []
var driver := VanDriver.new()

var _bounce := Spring.new(2.9, 0.20)      # x: öne arkaya yatma, y: çökme
var _swing := Spring.new(0.75, 0.42)
var _doors: Array[Node3D] = []
var _hinges: Array[float] = []            # m, kapıların menteşesinin x'i
var _lids: Array[Node3D] = []
var _lid := DROWSY
var _next_blink := 2.0
var _startled := 0.0
var _age := 0.0

func setup(piece: Node3D) -> void:
	global_transform = piece.global_transform
	add_child(rig)
	var model: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
	rig.add_child(_copy(model))
	for part: MeshInstance3D in model.find_children("van_*", "MeshInstance3D", false, false):
		var copy := _copy(part)
		copy.transform = part.transform
		if part.name.begins_with("van_wheel"):
			add_child(copy)
			wheels.append(copy)
			continue
		rig.add_child(copy)
		if part.name.begins_with("van_door"):
			_doors.append(copy)
			_hinges.append(copy.position.x)
		else:
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_lids.append(copy)
	var seat := Node3D.new()
	seat.transform = Transform3D(Basis(Vector3.UP, PI), DRIVER)
	seat.add_child(driver)
	rig.add_child(seat)
	model.hide()
	rig.add_child(lights)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ffd9a0")
	lamp.omni_range = 2.8
	lamp.light_energy = 0.9
	lamp.position = HOLD_LAMP
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 30.0
	rig.add_child(lamp)
	rig.add_child(haul)
	haul.landed.connect(thump)
	EventBus.loot_total_changed.connect(func(total: int, quota: int) -> void: running = total >= quota)

## Ağırlık bindi; `power` 1 iri bir eşyadır.
func thump(at: Vector3, power: float) -> void:
	_bounce.kick(Vector3(at.z, -1.0, 0.0) * KICK * power)
	_startled = STARTLED
	driver.startle(rig.to_global(at))

## Göz kapaklarının açıklığı: 0 kapalı, 1 uyanık.
func eyes() -> float:
	return inverse_lerp(SHUT, AWAKE, _lid)

func is_open() -> bool:
	return _swing.value.x > 0.95

static func _copy(model: MeshInstance3D) -> MeshInstance3D:
	var copy := MeshInstance3D.new()
	copy.mesh = model.mesh
	return copy

func _process(delta: float) -> void:
	_age += delta
	if _age > OPENS_AFTER:
		_open(delta)
	_look(delta)
	_bounce.update(delta)
	var sunk := _bounce.value.y * DIP - minf(haul.count() * SAG, SAG_MOST)
	var shake := Vector2(sin(_age * 71.0), sin(_age * 53.0)) * SHIVER if running else Vector2.ZERO
	rig.transform = Transform3D(Basis(Vector3.RIGHT, _bounce.value.x * NOD) * Basis(Vector3.BACK, shake.y).scaled(Vector3(1.0 - sunk * 0.4, 1.0 + sunk, 1.0 - sunk * 0.25)), Vector3.UP * shake.x)

## Uyuklarken yavaş yavaş, uyanıkken çabucak kırpar.
func _look(delta: float) -> void:
	_startled = maxf(_startled - delta, 0.0)
	_next_blink -= delta
	if _next_blink < -BLINK:
		_next_blink = randf_range(BLINKS.x, BLINKS.y)
	var awake := (running or _startled > 0.0) and not sneaking
	var rest := AWAKE if awake else SLY if sneaking else DROWSY
	_lid = move_toward(_lid, SHUT if _next_blink < 0.0 else rest, delta * LID_SPEED * (2.0 if awake else 1.0))
	for lid in _lids:
		lid.rotation = Vector3(_lid, signf(lid.position.x) * VanLights.SPLAY, 0.0)
	driver.mood = VanDriver.Mood.SNEAKING if sneaking else VanDriver.Mood.DRIVING if running else VanDriver.Mood.DOZING

## Kapı yan duvara çarpıp geri seker.
func _open(delta: float) -> void:
	var before := _swing.value.x
	var now := _swing.update(delta, Vector3.RIGHT).x
	if before < 1.0 and now >= 1.0:
		_bounce.kick(Vector3.DOWN * KICK * 0.2)
	var folded := minf(now, 2.0 - now)
	for i in _doors.size():
		var side := signf(_hinges[i])
		_doors[i].rotation.y = -FOLDED * folded * side
		_doors[i].position.x = _hinges[i] + side * SHIFT * smoothstep(0.3, 0.8, folded)
