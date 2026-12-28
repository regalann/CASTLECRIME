class_name TestCase
extends Node
## Bütün testlerin temeli. Kullanımı: tests/README.md
## Adı "test_" ile başlayan her fonksiyon ayrı bir testtir ve await kullanabilir.

var checks := 0
var failures: Array[String] = []

## Her testten önce ve sonra çalışır; gerekirse üstüne yaz.
func before_each() -> void:
	pass

func after_each() -> void:
	pass

func check(what: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures.append(what)

func equal(what: String, got: Variant, expected: Variant) -> void:
	check("%s: beklenen %s, gelen %s" % [what, expected, got], got == expected)

func near(what: String, got: float, expected: float, tolerance := 0.0001) -> void:
	check("%s: beklenen %s (±%s), gelen %s" % [what, expected, tolerance, got], absf(got - expected) <= tolerance)

## Fizik karesi bekler: await frames(10)
func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## _process içinde değişen bir şeye (ışık, yazı, görüntü) bakmadan önce: her _process en az n kez çalışmış olur.
## frames() buna yetmez, yüklü makinede iki fizik karesi tek çizim karesine sığar.
func process_frames(n := 1) -> void:
	for i in n + 1:  # process_frame, o karenin _process'lerinden önce gelir
		await get_tree().process_frame
