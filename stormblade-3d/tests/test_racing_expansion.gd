extends SceneTree
## Integration checks must be run in Godot; these are not visual/playtesting proof.

const RaceScene = preload("res://racing/racing_test.tscn")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _run() -> void:
	var scene := RaceScene.instantiate()
	root.add_child(scene)
	var racer = scene.get_node("Racer")
	var original = scene.get_node("StormGridTrack")
	var extension = scene.get_node("StormGridExpansion/ExtendedCourse")
	var outer = scene.get_node("StormGridExpansion/OuterCourse")
	_check(original.get_track_data().get_point_count() == 10, "Original route changed")
	_check(extension.get_track_data().get_point_count() == 12, "Expansion route missing")
	_check(outer.get_track_data().get_point_count() == 10, "Outer route missing")
	_check(extension.excluded_segments.has(11), "Extension must not duplicate its closing segment")
	await _settle(100)
	_check(racer.is_on_floor(), "Racer did not settle at original spawn")
	_check(racer.has_safe_position, "No validated safe position on original track")
	var local: Vector3 = racer.last_safe_position
	racer.cooldown_remaining = 4.0
	racer.global_position.y = -16.0
	await _settle(3)
	_check(
		racer.global_position.distance_to(local) < 2.0, "Fall did not use original safe position"
	)
	_check(racer.cooldown_remaining > 3.0, "Fall should preserve boost cooldown")
	# Test a separate elevated expansion section, not the original spawn.
	var data = extension.get_track_data()
	var section: Dictionary = data.get_segment(3)
	var sample: Dictionary = data.sample(section.start_distance + section.length * 0.5)
	racer.set_spawn(sample.position, sample.tangent)
	racer.has_safe_position = false
	await _settle(100)
	_check(racer.is_on_floor(), "Racer did not settle on elevated expansion")
	_check(racer.has_safe_position, "No validated safe position on elevated expansion")
	var elevated: Vector3 = racer.last_safe_position
	racer.global_position.y = -16.0
	await _settle(3)
	_check(
		racer.global_position.distance_to(elevated) < 2.0,
		"Fall did not use local elevated position"
	)
	# Verify a separate location on the far outer loop.
	var outer_data = outer.get_track_data()
	var outer_section: Dictionary = outer_data.get_segment(3)
	var outer_sample: Dictionary = outer_data.sample(
		outer_section.start_distance + outer_section.length * 0.5
	)
	racer.set_spawn(outer_sample.position, outer_sample.tangent)
	await _settle(100)
	_check(racer.is_on_floor() and racer.has_safe_position, "No safe point on outer loop")
	var outer_safe: Vector3 = racer.last_safe_position
	racer.global_position.y = -16.0
	await _settle(3)
	_check(racer.global_position.distance_to(outer_safe) < 2.0, "Outer-loop respawn is not local")
	# Jump onto the authored Storm Cut landing after approaching its lip.
	var heading := Vector3(1, 0, -1).normalized()
	racer.set_spawn(Vector3(179, 12.8, -284), heading)
	racer.has_safe_position = false
	await _settle(100)
	_check(racer.is_on_floor(), "Racer did not settle on jump approach")
	racer.speed = 33.0
	racer.velocity = heading * 33.0
	Input.action_press("storm_move_up")
	var airborne := false
	for i in range(90):
		await physics_frame
		if not racer.is_on_floor() and racer.global_position.y > 15.5:
			airborne = true
	Input.action_release("storm_move_up")
	_check(airborne, "Jump did not become airborne")
	_check(
		racer.is_on_floor() and racer.global_position.y > 16.0, "Jump did not land on elevated deck"
	)
	_check(racer.has_safe_position, "No validated safe position after jump landing")
	var landing_safe: Vector3 = racer.last_safe_position
	racer.global_position.y = -16.0
	await _settle(3)
	_check(racer.global_position.distance_to(landing_safe) < 2.0, "Jump-deck respawn is not local")
	scene.queue_free()
	if failed:
		quit(1)
	else:
		print("Racing expansion checks passed")
		quit(0)


func _settle(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
