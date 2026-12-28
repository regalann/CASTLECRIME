class_name CastleClock
extends RefCounted
## Şato saati: çan, gelgit, rüzgâr, asker müziği ve horlamanın zamanı.
## Yalnızca host'ta tutulur, sinyal yaymaz; onu GameDirector yapar. Süreler CastleTuning'dedir.

## Engel etiketi -> [dönem, dönemin sonunda açık kaldığı süre] (sn).
## Açık: çan çalıyor, su yüksek, rüzgâr esiyor, müzik sustu (kıpırdayan yakalanır), ejderha horluyor.
const CYCLES: Dictionary[StringName, Array] = {
	&"clock_gong": [CastleTuning.GONG_PERIOD, CastleTuning.GONG_TIME],
	&"tide": [CastleTuning.TIDE_PERIOD, CastleTuning.TIDE_HIGH_TIME],
	&"wind": [CastleTuning.WIND_PERIOD, CastleTuning.WIND_TIME],
	&"soldiers": [CastleTuning.MARCH_TIME + CastleTuning.FREEZE_TIME, CastleTuning.FREEZE_TIME],
	&"dragon": [CastleTuning.DRAGON_BREATH_PERIOD, CastleTuning.DRAGON_SNORE_TIME],
}
## Açıkken bütün gürültüyü örtenler.
const MASKING: Array[StringName] = [&"clock_gong", &"dragon"]

## Bugünkü şatoda işleyen dönemler: etiket -> geçen süre.
var _elapsed: Dictionary[StringName, float] = {}
var _on: Dictionary[StringName, bool] = {}
var _held: Dictionary[StringName, bool] = {}


## Soygun başlarken: yalnızca o günün şatosundaki engeller işler, hepsi kapalı başlar.
func start(day: int) -> void:
	stop()
	for tag in Castles.obstacles(day):
		if CYCLES.has(tag):
			_elapsed[tag] = 0.0


func stop() -> void:
	_elapsed.clear()
	_on.clear()
	_held.clear()


func is_on(tag: StringName) -> bool:
	return _on.get(tag, false)


## Şu an açık olan engeller.
func active() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_on.keys())
	return out


func masks_noise() -> bool:
	return MASKING.any(is_on)


## Tutulan engel kapalı kalır, bırakılınca dönemine baştan başlar.
## Müzik kutusunun kolu müziği böyle uzatır; uyanan ejderha böyle susar.
func hold(tag: StringName, held: bool) -> void:
	if not _elapsed.has(tag):
		return
	if held:
		_held[tag] = true
	else:
		_held.erase(tag)
	_elapsed[tag] = 0.0


## Zamanı ilerletir, açılan veya kapanan engelleri döndürür.
func tick(delta: float) -> Array[StringName]:
	var changed: Array[StringName] = []
	for tag in _elapsed:
		if not _held.has(tag):
			_elapsed[tag] += delta
		var now := ObstacleRules.cycle_on(_elapsed[tag], CYCLES[tag][0], CYCLES[tag][1])
		if now == is_on(tag):
			continue
		if now:
			_on[tag] = true
		else:
			_on.erase(tag)
		changed.append(tag)
	return changed
