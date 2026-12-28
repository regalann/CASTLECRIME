extends TestCase

class Drawn extends Node:
	var count := 0

	func _process(_delta: float) -> void:
		count += 1

func test_process_frames_waits() -> void:
	var node := Drawn.new()
	add_child(node)
	for n: int in [1, 3]:
		for from: Signal in [get_tree().physics_frame, get_tree().process_frame]:
			await from
			var before := node.count
			await process_frames(n)
			check("%d çizim karesi geçti, geçen %d" % [n, node.count - before], node.count - before >= n)
