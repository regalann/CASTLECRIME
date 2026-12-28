extends SceneTree
## Projedeki bütün test_*.gd dosyalarını bulur ve çalıştırır. Kolay yolu: tests/run.sh
## godot --headless --path . --script res://tests/run_tests.gd [-- [--file=res://...] süzgeç]

var _catcher := ErrorCatcher.new()
var _failed: Array[String] = []
var _tests := 0
var _checks := 0

func _initialize() -> void:
	OS.add_logger(_catcher)
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var filter := ""
	var files := ProjectFiles.find(["gd"])
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--file="):
			files = [arg.trim_prefix("--file=")]
		else:
			filter = arg
	for path in files:
		if path.get_file().begins_with("test_") and path.get_file() != "test_case.gd":
			await _run_file(path, filter)
	if _tests == 0:
		_failed.append("Hiç test bulunamadı (süzgeç: '%s')" % filter)
	for f in _failed:
		printerr("HATA: ", f)
	print("SONUÇ: %d test, %d kontrol, %d hata" % [_tests, _checks, _failed.size()])
	OS.remove_logger(_catcher)
	quit(1 if _failed else 0)

func _run_file(path: String, filter: String) -> void:
	_catcher.take()
	var script := load(path) as GDScript
	if script == null or not script.can_instantiate():
		_failed.append("%s açılamadı\n    %s" % [path, "\n    ".join(_catcher.take())])
		return
	var instance: Object = script.new()
	if not instance is TestCase:
		_failed.append("%s TestCase'ten türemiyor" % path)
		if not instance is RefCounted:
			instance.free()
		return
	instance.free()
	for m in script.get_script_method_list():
		var method: String = m.name
		var label := "%s:%s" % [path.trim_prefix("res://"), method]
		if method.begins_with("test_") and (filter.is_empty() or filter in label):
			await _run_test(script, method, label)

## Her test temiz bir örnekle çalışır.
func _run_test(script: GDScript, method: String, label: String) -> void:
	var test: TestCase = script.new()
	root.add_child(test)
	_catcher.take()
	var start := Time.get_ticks_msec()
	await test.before_each()
	await test.call(method)
	await test.after_each()
	var problems := test.failures.duplicate()
	_tests += 1
	_checks += test.checks
	if test.checks == 0:
		problems.append("hiç kontrol yapmadı")
	test.queue_free()
	await process_frame
	problems.append_array(_catcher.take())
	if problems:
		_failed.append("%s\n    %s" % [label, "\n    ".join(problems)])
	print("%s %s (%d ms)" % ["KALDI" if problems else "geçti", label, Time.get_ticks_msec() - start])
