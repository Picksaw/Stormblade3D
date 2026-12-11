extends SceneTree
## Requires Godot physics. Exercises authored trigger and landing, not just impulse math.

const RaceScene = preload("res://racing/racing_test.tscn")
const Expansion = preload("res://racing/storm_grid_expansion.gd")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene := RaceScene.instantiate()
	root.add_child(scene)
	var racer = scene.get_node("Racer")
	for jump in Expansion.JUMPS:
		for test_speed in [jump.minimum_speed, 32.0, 42.0]:
			var approach: Vector3 = jump.approach
			var lip: Vector3 = jump.lip
			var direction: Vector3 = (lip - approach).normalized()
			racer.set_spawn(approach.lerp(lip, 0.20), direction)
			for i in range(45):
				await physics_frame
			if not racer.is_on_floor():
				push_error("Approach did not settle: %s" % jump.name)
				failed = true
				continue
			racer.speed = test_speed
			var horizontal := Vector3(direction.x, 0, direction.z).normalized()
			racer.velocity = horizontal * float(test_speed)
			if float(test_speed) > racer.max_speed:
				racer.boost_remaining = 2.0
			Input.action_press("storm_move_up")
			var launched := false
			var landed := false
			for i in range(150):
				await physics_frame
				if racer.velocity.y > 3.0 and not racer.is_on_floor():
					launched = true
				if launched and racer.is_on_floor():
					for collision_index in range(racer.get_slide_collision_count()):
						var body: Object = racer.get_slide_collision(collision_index).get_collider()
						if body != null and body.has_meta("safe_segment_end"):
							var end: Vector3 = body.get_meta("safe_segment_end")
							if end.distance_to(jump.finish) < 0.01:
								landed = true
					if landed:
						break
			Input.action_release("storm_move_up")
			if not launched or not landed:
				push_error(
					(
						"Jump %s at %.1f: launched=%s landed=%s"
						% [jump.name, test_speed, launched, landed]
					)
				)
				failed = true
	scene.queue_free()
	quit(1 if failed else 0)
