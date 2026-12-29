class_name RunState
extends RefCounted
## Gecenin akışı: üs (lobi), yol, soygun, sonuç. Yalnızca host'ta tutulur, sinyal yaymaz; onu GameDirector yapar.
## Kuralların gerekçesi: docs/us.md ve docs/satolar.md, 1. bölüm.

const Phase := EventBus.Phase

var phase := Phase.LOBBY
## Gecenin şatosu; lobide haritadan seçilir.
var day := 1
## Bugün arabaya konan eşyaların değeri.
var total := 0
## Bugüne kadar hedefi tutan soygunların toplamı.
var run_total := 0
## Açık olan son şato: geçilenlerin bir fazlası. On şato da geçildiyse 11.
var best_day := 1
var hideout := Hideout.new()
## Bazı şatoların kapısı özel eşya ister (HideoutCatalog.ENTRY).
var entry_items := false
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
## Bu gece arabaya konan özel eşyalar.
var _found: Array[StringName] = []


func quota() -> int:
	return DayRules.quota(day, _counted)


func quota_met() -> bool:
	return total >= quota()


## Hedef soygun başlarken kesinleşir: ayrılan olursa düşer, dönerse eski hâline gelir,
## yeni katılan artırmaz. Hedef değiştiyse true döner.
func set_player_count(count: int) -> bool:
	var before := quota()
	_players = count
	if phase in [Phase.LOBBY, Phase.TRAVEL]:
		_counted = count
		crew = count
	elif phase == Phase.HEIST:
		_counted = mini(count, _players_at_start)
		crew = mini(crew, count)
	return quota() != before


func is_open(for_day: int) -> bool:
	return for_day >= 1 and (for_day < best_day or (for_day == best_day and needs().is_empty())) \
			and for_day <= Castles.count()


## Sıradaki şatonun kapısının istediği ama üste olmayanlar. Geçilmiş şatoya eşyasız da dönülür.
func needs() -> Array:
	return hideout.missing_for(best_day) if entry_items else []


func last_open() -> int:
	return mini(best_day, Castles.count())


## Hedefi daha önce tutmuş şato: sahibi artık tetiktedir.
func is_robbed() -> bool:
	return day < best_day


func choose_castle(new_day: int) -> bool:
	if phase != Phase.LOBBY or new_day == day or not is_open(new_day):
		return false
	day = new_day
	return true


## Üsten yola çıkılır; şato kurulunca advance() soygunu başlatır.
func depart() -> bool:
	if phase != Phase.LOBBY:
		return false
	phase = Phase.TRAVEL
	return true


## Host "devam" dediğinde sıradaki evreye geçer. Geçiş yoksa false döner.
## Soygun, süre dolmadan yalnızca hedefe ulaşıldıysa bitirilebilir.
func advance() -> bool:
	match phase:
		Phase.LOBBY, Phase.TRAVEL:
			_clear_day()
			_players_at_start = _counted
			time_left = DayRules.heist_time(day)
			phase = Phase.HEIST
		Phase.HEIST:
			if not quota_met():
				return false
			_end_heist()
		_:
			day = _next_day()
			_clear_day()
			_counted = _players
			crew = _players
			phase = Phase.LOBBY
	return true


## Sonuç ekranından sonra haritada seçili gelen şato: kazanana sıradaki, kaybedene aynısı, son şatoyu geçene ilki.
func _next_day() -> int:
	match phase:
		Phase.RESULTS:
			return day + 1 if best_day > Castles.count() else _frontier()
		Phase.VICTORY:
			return 1
	return day


## Daha geçilmemiş şato; kapısı kilitliyse eksik eşyanın bulunduğu şato.
func _frontier() -> int:
	for tag: StringName in needs():
		return HideoutCatalog.TREASURES.get(tag, best_day - 1)
	return last_open()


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


## Özel eşya kendi şatosunda bir kez bulunur. Yeni bulunduysa true döner.
func find_treasure(tag: StringName) -> bool:
	if phase != Phase.HEIST or HideoutCatalog.TREASURES.get(tag, 0) != day or hideout.owns(tag) or _found.has(tag):
		return false
	_found.append(tag)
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
	return {
		"day": _next_day(),
		"run_total": run_total,
		"best_day": best_day,
		"hideout": hideout.to_dict(),
	}


static func from_save(data: Dictionary, with_entry_items := false) -> RunState:
	var s := RunState.new()
	s.entry_items = with_entry_items
	s.day = mini(data.get("day", 1), Castles.count())
	s.run_total = data.get("run_total", 0)
	s.best_day = maxi(data.get("best_day", 1), s.day)
	s.hideout = Hideout.from_dict(data.get("hideout", {}))
	if not s.is_open(s.day):
		s.day = s._frontier()
	return s


func _end_heist() -> void:
	time_left = 0.0
	if quota_met():
		run_total += total
		hideout.win_night(total - quota(), _found)
		best_day = maxi(best_day, day + 1)
		phase = Phase.VICTORY if Castles.is_last_day(day) else Phase.RESULTS
	else:
		hideout.lose_night()
		phase = Phase.GAME_OVER


func _clear_day() -> void:
	total = 0
	time_left = 0.0
	_secured.clear()
	_jailed.clear()
	_found.clear()
