extends SceneTree

const TrackScript = preload("res://racing/storm_grid_track.gd")


func _initialize() -> void:
	var track := TrackScript.new()
	var start: Dictionary = track.sample_course(0.0)
	var wrapped: Dictionary = track.sample_course(track.total_length)
	var backwards: Dictionary = track.sample_course(-1.0)
	var near_finish: Dictionary = track.sample_course(track.total_length - 1.0)
	var ok := true
	if track.ROUTE.size() < 3 or track.total_length <= 0.0:
		ok = false
	if not start.position.is_equal_approx(wrapped.position):
		ok = false
	if not backwards.position.is_equal_approx(near_finish.position):
		ok = false
	for i in range(track.ROUTE.size()):
		var a: Vector3 = track.ROUTE[i]
		var b: Vector3 = track.ROUTE[(i + 1) % track.ROUTE.size()]
		if a.distance_to(b) <= 0.001:
			ok = false
	track.free()
	if ok:
		print("Track sampling checks passed")
		quit(0)
	else:
		push_error("Track sampling checks failed")
		quit(1)
