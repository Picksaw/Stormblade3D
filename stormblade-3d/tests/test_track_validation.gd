extends SceneTree
## Run with Godot --headless --path . --script res://tests/test_track_validation.gd

const RaceScene = preload("res://racing/racing_test.tscn")
const Expansion = preload("res://racing/storm_grid_expansion.gd")
const Validator = preload("res://racing/track_validator.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var scene := RaceScene.instantiate()
	root.add_child(scene)
	var builders: Array = [
		scene.get_node("StormGridTrack"),
		scene.get_node("StormGridExpansion/ExtendedCourse"),
		scene.get_node("StormGridExpansion/OuterCourse"),
	]
	var result: Dictionary = Validator.validate(builders, Expansion.JUMPS)
	for warning in result.warnings:
		print("TRACK WARNING: ", warning)
	for error in result.errors:
		push_error(error)
	var failed: bool = not result.errors.is_empty()
	scene.queue_free()
	quit(1 if failed else 0)
