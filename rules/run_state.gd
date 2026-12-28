class_name RunState
extends RefCounted
## Gün akışı: lobi, soygun, sonuç. Yalnızca host'ta tutulur, sinyal yaymaz; onu GameDirector yapar.
## Kuralların gerekçesi: docs/satolar.md, 1. bölüm.

const Phase := EventBus.Phase

var phase := Phase.LOBBY
var day := 1
## Bugün arabaya konan eşyaların değeri.
var total := 0
## 1. günden beri başarıyla biten soygunların toplamı.
var run_total := 0
var best_day := 1
var time_left := 0.0
## Rafların yüksekliğini belirleyen kişi sayısı. Lobide hedefle birlikte değişir; soygunda yalnızca düşer,
## çünkü ayrılan geri dönünce raflar yeniden yükselirse eşyalar kalanların elinden kaçar.
var crew := Tuning.MAX_PLAYERS

var _players := Tuning.MAX_PLAYERS
var _players_at_start := Tuning.MAX_PLAYERS
## Hedefin hesaplandığı kişi sayısı.
var _counted := Tuning.MAX_PLAYERS
var _secured: Dictionary[int, bool] = {}
var _jailed: Dictionary[int, bool] = {}


func quota() -> int:
	return DayRules.quota(day, _counted)


func quota_met() -> bool:
	return total >= quota()


## Hedef soygun başlarken kesinleşir: ayrılan olursa düşer, dönerse eski hâline gelir,
## yeni katılan artırmaz. Hedef değiştiyse true döner.
func set_player_count(count: int) -> bool:
	var before := quota()
	_players = count
	if phase == Phase.LOBBY:
		_counted = count
		crew = count
	elif phase == Phase.HEIST:
		_counted = mini(count, _players_at_start)
		crew = mini(crew, count)
	return quota() != before


## Host "devam" dediğinde sıradaki evreye geçer. Geçiş yoksa false döner.
## Soygun, süre dolmadan yalnızca hedefe ulaşıldıysa bitirilebilir.
func advance() -> bool:
	match phase:
		Phase.LOBBY:
			_clear_day()
			_players_at_start = _counted
			time_left = Tuning.HEIST_TIME
			phase = Phase.HEIST
		Phase.HEIST:
			if not quota_met():
				return false
			_end_heist()
		_:
			day = _next_day()
			if day == 1:
				run_total = 0
			_clear_day()
			_counted = _players
			crew = _players
			phase = Phase.LOBBY
	return true


## Sonuç ekranından sonra oynanacak gün: kazanan ilerler, kaybeden bölümünün başına döner,
## son şatoyu geçen baştan başlar.
func _next_day() -> int:
	match phase:
		Phase.RESULTS:
			return day + 1
		Phase.GAME_OVER:
			return Castles.chapter_start(day)
		Phase.VICTORY:
			return 1
	return day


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


## Oyundan çıkıp dönen oyuncu yeni kimlik alır, ama zindandan kurtulmaz.
func move_player(old_peer_id: int, new_peer_id: int) -> void:
	if _jailed.erase(old_peer_id):
		_jailed[new_peer_id] = true


## Oyundaki herkes zindandaysa soygunu bitirir ve true döner.
func end_if_all_jailed(players: Array[int]) -> bool:
	if phase != Phase.HEIST or players.is_empty() or not _jailed.has_all(players):
		return false
	_end_heist()
	return true


## Kayıt her zaman "bir sonraki lobi"yi gösterir: soygunun ortasında çıkan o güne baştan başlar,
## sonuç ekranında çıkan ne kazandığını kaybeder ne de yenilgiden kaçar.
func to_save() -> Dictionary:
	var next_day := _next_day()
	return {
		"day": next_day,
		"run_total": 0 if next_day == 1 else run_total,
		"best_day": best_day,
	}


static func from_save(data: Dictionary) -> RunState:
	var s := RunState.new()
	s.day = mini(data.get("day", 1), Castles.count())
	s.run_total = data.get("run_total", 0)
	s.best_day = maxi(data.get("best_day", 1), s.day)
	return s


func _end_heist() -> void:
	time_left = 0.0
	if quota_met():
		run_total += total
		best_day = maxi(best_day, mini(day + 1, Castles.count()))
		phase = Phase.VICTORY if Castles.is_last_day(day) else Phase.RESULTS
	else:
		phase = Phase.GAME_OVER


func _clear_day() -> void:
	total = 0
	time_left = 0.0
	_secured.clear()
	_jailed.clear()
