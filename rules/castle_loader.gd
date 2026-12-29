class_name CastleLoader
extends Node3D
## Üssü ve günün şatosunu yükler. Her makinede çalışır; hangisi olduğunu evreden ve günden kendisi bulur.
## Şatoya bağlı her iş (doğma yeri, kedi, sahip, eşya) phase_changed'i değil EventBus.castle_ready'yi bekler.

## Şato kuruldu, gezinme haritası hazır, castle_ready'yi bekleyen her iş de yapıldı, birkaç kare de çizildi.
signal loaded(day: int)

## Şato kurulurken oyun donar. Yol ekranı o donmadan önce çizilsin diye bu kadar kare beklenir. Çizim sinyali
## beklenmez: penceresi küçültülmüş oyun hiç çizmez, ekibi yolda bırakır.
const FRAMES_TO_DRAW_TRAVEL := 3

## Kurulan şato perdenin arkasında bu kadar kare çizilir: ekran kartı hazırlığını yolda yapar, soygunun ilk anı takılmaz.
const WARM_UP_FRAMES := 5

## Üssün sahnesi. Boşsa üs yoktur: lobide günün şatosu kurulur, soygun yola çıkmadan başlar.
@export_file("*.tscn") var hideout_scene := ""

## Şu anki şato ya da üs; ilk günden önce null.
var castle: Level
## castle hangi günün şatosu; üs ise Castles.HIDEOUT.
var day := Castles.HIDEOUT
## Yeni şatonun raflarını belirleyen kişi sayısı. Kurulu şato sayı değişince kendini uydurur.
var players := Tuning.MAX_PLAYERS
## Yeni şatodaki eşyaların yerini belirleyen sayı; 0 ise plandaki yerleri.
var night_seed := 0
## Günü sahne yoluna çevirir. Testler kendi sahnesini verir.
var scene_for_day: Callable = CastleList.scene_for_day

var _is_ready := false
## Her yükleme isteğinde artar; bekleyen eski istek böyle vazgeçer.
var _requests := 0


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.crew_size_changed.connect(_on_crew_size_changed)
	EventBus.night_rolled.connect(func(rolled: int) -> void: night_seed = rolled)


func is_loaded(for_day: int) -> bool:
	return _is_ready and day == for_day


func _on_crew_size_changed(count: int) -> void:
	players = clampi(count, 1, Tuning.MAX_PLAYERS)


## Lobi yeni gündür: aynı şato bile olsa baştan kurulur. Sonradan katılan oyuncu lobiyi kaçırmış olabilir.
func _on_phase_changed(phase: EventBus.Phase, new_day: int) -> void:
	if phase == EventBus.Phase.TRAVEL:
		_load_behind_travel_screen(new_day)
	elif phase == EventBus.Phase.LOBBY and hideout_scene:
		_load(Castles.HIDEOUT)
	elif phase == EventBus.Phase.LOBBY or new_day != day:
		_load(new_day)


func _load_behind_travel_screen(new_day: int) -> void:
	_requests += 1
	if await _frames_pass(FRAMES_TO_DRAW_TRAVEL):
		_load(new_day)


func _load(new_day: int) -> void:
	_requests += 1
	var request := _requests
	var path: String = hideout_scene if new_day == Castles.HIDEOUT else scene_for_day.call(new_day)
	var scene := load(path) as PackedScene
	if scene == null:
		push_error("%d. günün şatosu yüklenemedi: %s" % [new_day, path])
		return
	# Eski şato önce çıkar: noktaları ve gezinme bölgesi yenisine karışmaz.
	if castle:
		remove_child(castle)
		castle.queue_free()
	var next: Level = scene.instantiate()
	castle = next
	day = new_day
	_is_ready = false
	next.day = new_day
	next.players = players
	next.night_seed = night_seed
	add_child(next)
	await next.wait_navigation()
	if request != _requests:
		return
	_is_ready = true
	# Sıra önemli: host soygunu "loaded" haberiyle başlatır. İstemcinin yerleşme isteği (castle_ready) o haberden
	# sonra giderse soygunun içine düşer ve yürümeye başlamış oyuncuyu doğma yerine geri koyar.
	EventBus.night_star_chosen.emit(next.star())
	EventBus.castle_ready.emit(new_day)
	if await _frames_pass(WARM_UP_FRAMES):
		loaded.emit(new_day)


## Bu kadar kare bekler. Arada odadan çıkıldıysa ya da başka bir yer istendiyse false döner.
func _frames_pass(count: int) -> bool:
	var request := _requests
	for i in count:
		await get_tree().process_frame
		if not is_inside_tree() or request != _requests:
			return false
	return true
