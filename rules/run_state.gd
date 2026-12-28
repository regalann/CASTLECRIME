class_name RunState
extends RefCounted
## Gün akışı: lobi, soygun, sonuç. Yalnızca host'ta tutulur, sinyal yaymaz; onu GameDirector yapar.

const Phase := EventBus.Phase

var phase := Phase.LOBBY
var day := 1
## Bugün arabaya konan eşyaların değeri.
var total := 0
## Bu denemede başarıyla biten günlerin toplamı.
var run_total := 0
var best_day := 1
var time_left := 0.0

var _secured: Dictionary[int, bool] = {}
var _jailed: Dictionary[int, bool] = {}


func quota() -> int:
	return DayRules.quota(day)


func quota_met() -> bool:
	return total >= quota()


## Host "devam" dediğinde sıradaki evreye geçer. Geçiş yoksa false döner.
## Soygun, süre dolmadan yalnızca hedefe ulaşıldıysa bitirilebilir.
func advance() -> bool:
	match phase:
		Phase.LOBBY:
			_clear_day()
			time_left = Tuning.HEIST_TIME
			phase = Phase.HEIST
		Phase.HEIST:
			if not quota_met():
				return false
			_end_heist()
		Phase.RESULTS:
			day += 1
			_clear_day()
			phase = Phase.LOBBY
		Phase.GAME_OVER:
			day = 1
			run_total = 0
			_clear_day()
			phase = Phase.LOBBY
	return true


## Süreyi ilerletir. Süre bu adımda bittiyse true döner.
func tick(delta: float) -> bool:
	if phase != Phase.HEIST:
		return false
	time_left = maxf(time_left - delta, 0.0)
	if time_left > 0.0:
		return false
	_end_heist()
	return true


## Aynı eşya bir günde bir kez sayılır. Sayıldıysa true döner.
func secure_item(item_id: int, value: int) -> bool:
	if phase != Phase.HEIST or value <= 0 or _secured.has(item_id):
		return false
	_secured[item_id] = true
	total += value
	return true


func jail(peer_id: int) -> void:
	if phase == Phase.HEIST:
		_jailed[peer_id] = true


func free_player(peer_id: int) -> void:
	_jailed.erase(peer_id)


## Oyundaki herkes zindandaysa soygunu bitirir ve true döner.
func end_if_all_jailed(players: Array[int]) -> bool:
	if phase != Phase.HEIST or players.is_empty() or not _jailed.has_all(players):
		return false
	_end_heist()
	return true


## Kayıt her zaman "bir sonraki lobi"yi gösterir: soygunun ortasında çıkan o güne baştan başlar,
## sonuç ekranında çıkan ne kazandığını kaybeder ne de yenilgiden kaçar.
func to_save() -> Dictionary:
	var next_day := day
	if phase == Phase.RESULTS:
		next_day = day + 1
	elif phase == Phase.GAME_OVER:
		next_day = 1
	return {
		"day": next_day,
		"run_total": 0 if phase == Phase.GAME_OVER else run_total,
		"best_day": maxi(best_day, next_day),
	}


static func from_save(data: Dictionary) -> RunState:
	var s := RunState.new()
	s.day = data.get("day", 1)
	s.run_total = data.get("run_total", 0)
	s.best_day = maxi(data.get("best_day", 1), s.day)
	return s


func _end_heist() -> void:
	time_left = 0.0
	if quota_met():
		run_total += total
		best_day = maxi(best_day, day + 1)
		phase = Phase.RESULTS
	else:
		phase = Phase.GAME_OVER


func _clear_day() -> void:
	total = 0
	time_left = 0.0
	_secured.clear()
	_jailed.clear()
