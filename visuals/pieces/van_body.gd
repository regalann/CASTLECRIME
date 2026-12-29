class_name VanBody
extends Node3D
## Kaçış kamyonetinin görünen gövdesi: modelin kopyasıdır. Yüklenince yaylanır, motoru çalışınca titrer, arka kapıları
## gün başında savrulup yanlara yaslanır. Çarpışan asıl model yerinden oynamaz, yalnızca görünmez olur.

const HINGE := Vector3(0.9, 0.6, -2.3)    # m, kapıların menteşesi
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

## Yaylanan her şey bunun altındadır.
var rig := Node3D.new()
var haul := VanHaul.new()
var lights := VanLights.new()
var running := false

var _bounce := Spring.new(2.9, 0.20)      # x: öne arkaya yatma, y: çökme
var _swing := Spring.new(0.75, 0.42)
var _doors: Array[Node3D] = []
var _age := 0.0

func setup(piece: Node3D) -> void:
	global_transform = piece.global_transform
	add_child(rig)
	var model: MeshInstance3D = piece.find_children("*", "MeshInstance3D", true, false)[0]
	rig.add_child(_copy(model))
	for side: float in [1.0, -1.0]:
		var hinge := Node3D.new()
		hinge.position = HINGE * Vector3(side, 1, 1)
		hinge.add_child(_copy(model.find_child("van_door_left" if side > 0.0 else "van_door_right", true, false)))
		rig.add_child(hinge)
		_doors.append(hinge)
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
	_bounce.update(delta)
	var sunk := _bounce.value.y * DIP - minf(haul.count() * SAG, SAG_MOST)
	var shake := Vector2(sin(_age * 71.0), sin(_age * 53.0)) * SHIVER if running else Vector2.ZERO
	rig.transform = Transform3D(Basis(Vector3.RIGHT, _bounce.value.x * NOD) * Basis(Vector3.BACK, shake.y).scaled(Vector3(1.0 - sunk * 0.4, 1.0 + sunk, 1.0 - sunk * 0.25)), Vector3.UP * shake.x)

## Kapı yan duvara çarpıp geri seker.
func _open(delta: float) -> void:
	var before := _swing.value.x
	var now := _swing.update(delta, Vector3.RIGHT).x
	if before < 1.0 and now >= 1.0:
		_bounce.kick(Vector3.DOWN * KICK * 0.2)
	var folded := minf(now, 2.0 - now)
	for door in _doors:
		var side := signf(door.position.x)
		door.rotation.y = -FOLDED * folded * side
		door.position.x = side * (HINGE.x + SHIFT * smoothstep(0.3, 0.8, folded))
