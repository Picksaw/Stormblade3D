extends SceneTree

const MovementScript = preload("res://scripts/player_movement.gd")
const DT := 1.0 / 60.0
var failed := false


func _initialize() -> void:
	_test_diagonal_speed()
	_test_deceleration()
	_test_boundaries_and_sliding()
	_test_deadzone_and_pause()
	if failed:
		push_error("Movement checks failed")
		quit(1)
	else:
		print("Movement checks passed")
		quit(0)


func _make_controller() -> Node:
	var controller := MovementScript.new()
	var hero := Node3D.new()
	var parts: Array[Node3D] = []
	for i in range(4):
		var part := Node3D.new()
		hero.add_child(part)
		parts.append(part)
	controller.add_child(hero)
	controller.configure(hero, parts[0], parts[1], parts[2], parts[3])
	controller.arena_half_extents = Vector2(100.0, 100.0)
	return controller


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _test_diagonal_speed() -> void:
	var straight = _make_controller()
	var diagonal = _make_controller()
	for i in range(120):
		straight.step_movement(Vector2.RIGHT, DT)
		diagonal.step_movement(Vector2(1.0, 1.0), DT)
	var a: float = Vector2(straight.hero.position.x, straight.hero.position.z).length()
	var b: float = Vector2(diagonal.hero.position.x, diagonal.hero.position.z).length()
	_check(absf(a - b) < 0.001, "Diagonal travel should match straight travel")
	_check(absf(diagonal.velocity.length() - diagonal.max_speed) < 0.001, "Maximum speed exceeded")
	straight.free()
	diagonal.free()


func _test_deceleration() -> void:
	var controller = _make_controller()
	for i in range(60):
		controller.step_movement(Vector2.UP, DT)
	var speed_before: float = controller.velocity.length()
	controller.step_movement(Vector2.ZERO, DT)
	_check(controller.velocity.length() < speed_before, "Release should slow movement")
	for i in range(30):
		controller.step_movement(Vector2.ZERO, DT)
	_check(controller.velocity.is_zero_approx(), "Release should eventually stop movement")
	controller.free()


func _test_boundaries_and_sliding() -> void:
	var controller = _make_controller()
	controller.arena_half_extents = Vector2(1.0, 100.0)
	for i in range(180):
		controller.step_movement(Vector2(1.0, 1.0), DT)
	_check(controller.hero.position.x <= 1.0, "Player escaped the arena boundary")
	_check(controller.hero.position.z > 2.0, "Player should slide along a boundary")
	_check(is_zero_approx(controller.velocity.x), "Blocked velocity should be cleared")
	controller.free()


func _test_deadzone_and_pause() -> void:
	var controller = _make_controller()
	controller.set_touch_direction(Vector2(0.01, 0.0))
	_check(controller.touch_direction.is_zero_approx(), "Touch dead zone should suppress drift")
	controller.set_touch_direction(Vector2(1.0, 1.0))
	_check(controller.touch_direction.length() <= 1.0001, "Touch input should be capped")
	controller.velocity = Vector2(2.0, 0.0)
	controller.set_paused(true)
	_check(controller.velocity.is_zero_approx(), "Pause should clear velocity")
	_check(controller.touch_direction.is_zero_approx(), "Pause should clear touch input")
	controller.free()
