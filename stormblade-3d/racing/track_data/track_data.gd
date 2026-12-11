extends RefCounted
## Closed piecewise-linear 3D centerline. Distances are measured along 3D segments.
## Configure once; getters return copies so consumers cannot invalidate cached distances.

var _points := PackedVector3Array()
var _width := 0.0
var _metadata := {}
var _cumulative := PackedFloat32Array()
var _total_length := 0.0


func configure(points: PackedVector3Array, width: float, metadata: Dictionary = {}) -> bool:
	# Reject degenerate vertical/zero segments: neither has a stable horizontal lateral axis.
	if is_valid() or points.size() < 3 or not is_finite(width) or width <= 0.0:
		return false
	var cumulative := PackedFloat32Array()
	var total := 0.0
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		if not a.is_finite() or not b.is_finite():
			return false
		var delta := b - a
		if Vector2(delta.x, delta.z).length_squared() < 0.000001:
			return false
		cumulative.append(total)
		total += delta.length()
	_points = points.duplicate()
	_width = width
	_metadata = metadata.duplicate(true)
	_cumulative = cumulative
	_total_length = total
	return true


func is_valid() -> bool:
	return _points.size() >= 3 and _total_length > 0.0


func get_point_count() -> int:
	return _points.size()


func get_point(index: int) -> Vector3:
	return _points[index]


func get_points() -> PackedVector3Array:
	return _points.duplicate()


func get_width() -> float:
	return _width


func get_metadata() -> Dictionary:
	return _metadata.duplicate(true)


func get_total_length() -> float:
	return _total_length


func get_cumulative_distances() -> PackedFloat32Array:
	return _cumulative.duplicate()


func get_segment(index: int) -> Dictionary:
	if index < 0 or index >= _points.size():
		return {}
	var a := _points[index]
	var b := _points[(index + 1) % _points.size()]
	var tangent := (b - a).normalized()
	return {
		"index": index,
		"start": a,
		"end": b,
		"start_distance": _cumulative[index],
		"length": a.distance_to(b),
		"tangent": tangent,
		"lateral": Vector3(-tangent.z, 0.0, tangent.x).normalized(),
		"elevation_delta": b.y - a.y,
	}


func sample(distance: float) -> Dictionary:
	if not is_valid() or not is_finite(distance):
		return {}
	var wrapped := fposmod(distance, _total_length)
	for i in range(_points.size()):
		var segment := get_segment(i)
		var segment_length: float = segment.length
		if wrapped <= _cumulative[i] + segment_length or i == _points.size() - 1:
			var t := clampf((wrapped - _cumulative[i]) / segment_length, 0.0, 1.0)
			var position: Vector3 = segment.start.lerp(segment.end, t)
			return {
				"position": position,
				"tangent": segment.tangent,
				"direction": segment.tangent,  # Compatibility with existing sample_course callers.
				"lateral": segment.lateral,
				"elevation": position.y,
				"segment": i,
				"segment_t": t,
				"distance": wrapped,
			}
	return {}


func get_corner_offset(index: int) -> Vector3:
	# Matches the original track builder's miter exactly, including its miter clamp.
	var count := _points.size()
	if count < 3:
		return Vector3.ZERO
	var previous := _points[posmod(index - 1, count)]
	var current := _points[posmod(index, count)]
	var following := _points[posmod(index + 1, count)]
	var incoming := Vector3(current.x - previous.x, 0, current.z - previous.z).normalized()
	var outgoing := Vector3(following.x - current.x, 0, following.z - current.z).normalized()
	var normal_a := Vector3(-incoming.z, 0, incoming.x)
	var normal_b := Vector3(-outgoing.z, 0, outgoing.x)
	var miter := (normal_a + normal_b).normalized()
	var denominator := maxf(miter.dot(normal_a), 0.25)
	return miter * (_width * 0.5 / denominator)
