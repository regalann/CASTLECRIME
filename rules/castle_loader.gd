class_name CastleLoader
extends Node3D
## Üssü ve günün şatosunu yükler. Her makinede çalışır; hangisi olduğunu evreden ve günden kendisi bulur.
## Şatoya bağlı her iş (doğma yeri, kedi, sahip, eşya) phase_changed'i değil EventBus.castle_ready'yi bekler.

## Şato kuruldu, gezinme haritası hazır, castle_ready'yi bekleyen her iş de yapıldı.
signal loaded(day: int)

## Üssün sahnesi. Boşsa üs yoktur: lobide günün şatosu kurulur, soygun yola çıkmadan başlar.
@export_file("*.tscn") var hideout_scene := ""

## Şu anki şato ya da üs; ilk günden önce null.
var castle: Level
## castle hangi günün şatosu; üs ise Castles.HIDEOUT.
var day := Castles.HIDEOUT
## Yeni şatonun raflarını belirleyen kişi sayısı. Kurulu şato sayı değişince kendini uydurur.
var players := Tuning.MAX_PLAYERS
## Günü sahne yoluna çevirir. Testler kendi sahnesini verir.
var scene_for_day: Callable = CastleList.scene_for_day

var _is_ready := false


func _ready() -> void:
	EventBus.phase_changed.connect(_on_phase_changed)
	EventBus.crew_size_changed.connect(_on_crew_size_changed)


func is_loaded(for_day: int) -> bool:
	return _is_ready and day == for_day


func _on_crew_size_changed(count: int) -> void:
	players = clampi(count, 1, Tuning.MAX_PLAYERS)


## Lobi yeni gündür: aynı şato bile olsa baştan kurulur. Sonradan katılan oyuncu lobiyi kaçırmış olabilir.
func _on_phase_changed(phase: EventBus.Phase, new_day: int) -> void:
	if phase == EventBus.Phase.LOBBY and hideout_scene:
		_load(Castles.HIDEOUT)
	elif phase in [EventBus.Phase.LOBBY, EventBus.Phase.TRAVEL] or new_day != day:
		_load(new_day)


func _load(new_day: int) -> void:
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
	add_child(next)
	await next.wait_navigation()
	if castle != next:
		return
	_is_ready = true
	# Sıra önemli: host soygunu "loaded" haberiyle başlatır. İstemcinin yerleşme isteği (castle_ready) o haberden
	# sonra giderse soygunun içine düşer ve yürümeye başlamış oyuncuyu doğma yerine geri koyar.
	EventBus.castle_ready.emit(new_day)
	loaded.emit(new_day)
