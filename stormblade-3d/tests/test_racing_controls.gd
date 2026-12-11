extends SceneTree
## Physics integration checks; requires Godot, not a replacement for playtesting.

const RaceScene = preload("res://racing/racing_test.tscn")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _frames(count: int) -> void:
	for i in range(count):
		await physics_frame


func _run() -> void:
	var scene := RaceScene.instantiate()
	root.add_child(scene)
	var racer = scene.get_node("Racer")
	var map = scene.get_node("CanvasLayer/RacingHUD").minimap
	await _frames(90)
	_check(racer.is_on_floor(), "Racer did not settle")
	_check(map.segments.size() == 50, "Map route or jump segments missing")
	var clipped: PackedVector2Array = map._clip(
		Vector2(-10, 5), Vector2(20, 5), Rect2(0, 0, 10, 10)
	)
	_check(
		(
			clipped.size() == 2
			and clipped[0].is_equal_approx(Vector2(0, 5))
			and clipped[1].is_equal_approx(Vector2(10, 5))
		),
		"Map clipping failed"
	)
	map.toggle_zoom()
	_check(map.local_view, "Map zoom did not toggle")
	Input.action_press("storm_move_down")
	await _frames(45)
	Input.action_release("storm_move_down")
	_check(racer.speed < -1.0, "Reverse did not engage")
	racer.reset_racer()
	await _frames(30)
	racer.speed = 8.0
	var low_heading: float = racer.heading
	Input.action_press("storm_move_right")
	await _frames(5)
	Input.action_release("storm_move_right")
	_check(absf(racer.heading - low_heading) > 0.05, "Low-speed steering did not respond")
	racer.reset_racer()
	await _frames(30)
	racer.speed = 30.0
	var high_heading: float = racer.heading
	Input.action_press("storm_move_right")
	await _frames(5)
	Input.action_release("storm_move_right")
	_check(absf(racer.heading - high_heading) > 0.05, "High-speed steering did not respond")
	scene.queue_free()
	quit(1 if failed else 0)
