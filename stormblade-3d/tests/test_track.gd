extends SceneTree

const TrackScript = preload("res://racing/storm_grid_track.gd")
const Template = preload("res://racing/track_data/storm_grid_template.gd")
const TrackData = preload("res://racing/track_data/track_data.gd")
const EXPECTED := [
	Vector3(0, 0, 35),
	Vector3(0, 0, -30),
	Vector3(0, 4, -75),
	Vector3(25, 8, -100),
	Vector3(85, 8, -100),
	Vector3(110, 8, -75),
	Vector3(110, 3, -20),
	Vector3(85, 0, 5),
	Vector3(35, 0, 5),
	Vector3(35, 0, 35),
]
var failed := false


func _initialize() -> void:
	_test_template_and_sampling()
	_test_validation_and_copies()
	_test_track_compatibility()
	if failed:
		push_error("Track-data checks failed")
		quit(1)
	else:
		print("Track-data checks passed")
		quit(0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _test_template_and_sampling() -> void:
	var data = Template.create()
	_check(data != null, "Template should create data")
	if data == null:
		return
	_check(data.get_point_count() == EXPECTED.size(), "Original point count changed")
	_check(is_equal_approx(data.get_width(), 14.0), "Original width changed")
	_check(data.get_metadata().get("id") == "storm_grid", "Metadata missing")
	var expected_length := 0.0
	for i in range(EXPECTED.size()):
		var a: Vector3 = EXPECTED[i]
		var b: Vector3 = EXPECTED[(i + 1) % EXPECTED.size()]
		_check(data.get_point(i).is_equal_approx(a), "Original route point changed")
		expected_length += a.distance_to(b)
		var segment: Dictionary = data.get_segment(i)
		_check(segment.index == i and segment.start.is_equal_approx(a), "Incorrect segment")
		var middle: Dictionary = data.sample(segment.start_distance + segment.length * 0.5)
		_check(middle.segment == i, "Sample should identify its segment")
		_check(middle.position.distance_to(a.lerp(b, 0.5)) < 0.0001, "Incorrect midpoint")
		_check(middle.tangent.is_equal_approx((b - a).normalized()), "Incorrect tangent")
		_check(absf(middle.lateral.length() - 1.0) < 0.0001, "Lateral should be normalized")
		_check(absf(middle.tangent.dot(middle.lateral)) < 0.0001, "Lateral should be perpendicular")
		_check(is_equal_approx(middle.elevation, middle.position.y), "Incorrect elevation")
	_check(absf(data.get_total_length() - expected_length) < 0.001, "Incorrect route length")
	_check(
		data.sample(0).position.is_equal_approx(data.sample(data.get_total_length()).position),
		"Loop should wrap"
	)
	_check(
		data.sample(-1).position.is_equal_approx(data.sample(data.get_total_length() - 1).position),
		"Negative distance should wrap"
	)
	_check(data.get_segment(-1).is_empty(), "Invalid segment should be rejected")


func _test_validation_and_copies() -> void:
	var data = TrackData.new()
	_check(not data.configure(PackedVector3Array(), 14.0), "Empty route should be rejected")
	var valid := PackedVector3Array([Vector3.ZERO, Vector3(10, 0, 0), Vector3(10, 2, 10)])
	_check(not data.configure(valid, 0.0), "Zero width should be rejected")
	var repeated := PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3(10, 0, 10)])
	_check(not data.configure(repeated, 14.0), "Duplicate segment should be rejected")
	var vertical := PackedVector3Array([Vector3.ZERO, Vector3.UP, Vector3(10, 0, 10)])
	_check(not data.configure(vertical, 14.0), "Vertical segment should be rejected")
	_check(data.configure(valid, 14.0, {"nested": {"name": "original"}}), "Valid route rejected")
	_check(not data.configure(valid, 12.0), "Configured data must not be mutated")
	valid[0] = Vector3(100, 0, 0)
	_check(data.get_point(0).is_equal_approx(Vector3.ZERO), "Input array should be copied")
	var returned: PackedVector3Array = data.get_points()
	returned[0] = Vector3(50, 0, 0)
	_check(data.get_point(0).is_equal_approx(Vector3.ZERO), "Returned points should be copied")
	var metadata: Dictionary = data.get_metadata()
	metadata.nested.name = "changed"
	_check(data.get_metadata().nested.name == "original", "Metadata should be deeply copied")


func _test_track_compatibility() -> void:
	var track := TrackScript.new()
	var start: Dictionary = track.sample_course(0.0)
	_check(not start.is_empty(), "Track should lazily initialize before entering a scene")
	_check(start.position.is_equal_approx(EXPECTED[0]), "Track sampler start changed")
	_check(
		is_equal_approx(track.total_length, track.get_track_data().get_total_length()),
		"Track length mismatch"
	)
	_check(track.cumulative_distances.size() == EXPECTED.size(), "Distance cache mismatch")
	var replacement = TrackData.new()
	var points := PackedVector3Array([Vector3.ZERO, Vector3(5, 0, 0), Vector3(5, 1, 5)])
	_check(replacement.configure(points, 9.0), "Alternative data should configure")
	_check(
		track.set_track_data(replacement), "Builder should accept valid data before entering scene"
	)
	_check(track.get_track_data() == replacement, "Builder should retain shared data")
	_check(is_equal_approx(track.track_width, 9.0), "Builder width should follow shared data")
	track.free()
