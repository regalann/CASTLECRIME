class_name MoveGuard
extends RefCounted
## Host'un bir oyuncu için tuttuğu hareket denetimi.
## Paketler düzensiz gelir, bu yüzden tek adımın hızına değil zamanla biriken hareket payına bakar.

var _position: Vector3
var _time := 0.0
var _run_budget := 0.0
var _rise_budget := 0.0
var _started := false

## Host oyuncuyu bir yere koydu. Orada bir arkadaşı duruyorsa motor onu ilk adımda dışarı iter; pay bunun içindir.
## Geri çekilene bu pay verilmez: hile yapan, kendini geri çektire çektire onu biriktirirdi.
func restart(position: Vector3, now: float) -> void:
	_position = position
	_time = now
	_run_budget = NetConfig.LANDING_ROOM
	_rise_budget = NetConfig.LANDING_ROOM
	_started = true

## Hareket kabul edilirse true. max_speed: yatay, m/sn. Düşme sınırlanmaz.
func accept(position: Vector3, now: float, max_speed: float) -> bool:
	if not _started:
		restart(position, now)
		return true
	var elapsed := now - _time
	_time = now
	_run_budget = minf(_run_budget + elapsed * max_speed, max_speed * NetConfig.SPEED_BUDGET_TIME)
	_rise_budget = minf(_rise_budget + elapsed * NetConfig.MAX_RISE_SPEED,
			NetConfig.MAX_RISE_SPEED * NetConfig.SPEED_BUDGET_TIME)
	var step := position - _position
	var run := Vector2(step.x, step.z).length()
	var rise := maxf(step.y, 0.0)
	if run > _run_budget or rise > _rise_budget:
		return false
	_run_budget -= run
	_rise_budget -= rise
	_position = position
	return true
