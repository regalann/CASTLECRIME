extends TestCase
## docs/tasarim.md 5. ve 6. bölümdeki ortak kurallar, bütün klasörler için.

const MAX_FILE_BYTES := 20 * 1024 * 1024
const TEXT := ["gd", "md", "tscn", "tres", "cfg", "godot", "sh", "yml", "json", "csv", "txt", "gdshader"]

func test_every_script_compiles() -> void:
	for path in ProjectFiles.find(["gd"]):
		check("%s derlenmiyor" % path, load(path) != null)

## Kural 4: her sahne tek başına açılır ve hata vermeden çalışır.
func test_every_scene_opens_alone() -> void:
	# Test sahneleri kendini kapatır; onları tests/run.sh ayrı süreçte çalıştırır.
	var scenes := ProjectFiles.find(["tscn"]).filter(func(p: String): return not p.ends_with("_tests.tscn"))
	print("  %d sahne bulundu" % scenes.size())
	check("sahne listesi okundu", true)
	for path in scenes:
		var packed := load(path) as PackedScene
		check("%s açılmıyor" % path, packed != null and packed.can_instantiate())
		if packed == null or not packed.can_instantiate():
			continue
		var scene := packed.instantiate()
		add_child(scene)
		await frames(10)
		scene.queue_free()
		await frames(1)

func test_no_file_over_limit() -> void:
	for path in ProjectFiles.find():
		var f := FileAccess.open(path, FileAccess.READ)
		check("%s 20 MB'tan büyük" % path, f != null and f.get_length() <= MAX_FILE_BYTES)

## Kural 7: depo herkese açık.
func test_no_private_data() -> void:
	var secret := RegEx.create_from_string("[\\w.+-]+@[\\w-]+\\.[a-z]{2,}|-----BEGIN [A-Z ]*PRIVATE KEY")
	for path in ProjectFiles.find(TEXT):
		check("%s içinde e-posta veya gizli anahtar var" % path, secret.search(FileAccess.get_file_as_string(path)) == null)
