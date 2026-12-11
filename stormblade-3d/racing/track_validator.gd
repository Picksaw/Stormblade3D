extends RefCounted
## Conservative geometry diagnostics; not a substitute for physics/playtesting.

const MIN_WIDTH := 7.0
const MIN_CLEARANCE := 3.0


static func validate(builders: Array, jumps: Array) -> Dictionary:
	var errors: Array[String] = []
	var warnings: Array[String] = []
	var segments: Array[Dictionary] = []
	for builder in builders:
		var data = builder.get_track_data()
		if data == null or not data.is_valid():
			errors.append("Missing or invalid track data")
			continue
		if data.get_width() < MIN_WIDTH:
			errors.append("Track is too narrow: %s" % builder.name)
		var recovery_count := 0
		for i in range(data.get_point_count()):
			if builder.excluded_segments.has(i):
				continue
			var segment: Dictionary = data.get_segment(i)
			var a: Vector3 = segment.start
			var b: Vector3 = segment.end
			var horizontal: float = Vector2(b.x - a.x, b.z - a.z).length()
			if horizontal < 1.0:
				errors.append("Degenerate segment: %s %d" % [builder.name, i])
				continue
			if absf(b.y - a.y) / horizontal > 0.45:
				errors.append("Excessive grade: %s %d" % [builder.name, i])
			if horizontal >= 24.0 and absf(b.y - a.y) / horizontal <= 0.06:
				recovery_count += 1
			var offset_a: Vector3 = builder.get_surface_offset(i)
			var offset_b: Vector3 = builder.get_surface_offset((i + 1) % data.get_point_count())
			var left_a: Vector3 = a - offset_a
			var right_a: Vector3 = a + offset_a
			var left_b: Vector3 = b - offset_b
			var right_b: Vector3 = b + offset_b
			# Godot's clockwise collision triangle normal is (a-c) cross (a-b).
			if (
				(left_a - right_a).cross(left_a - right_b).y <= 0.0
				or (left_a - right_b).cross(left_a - left_b).y <= 0.0
			):
				errors.append("Inverted collision triangles: %s %d" % [builder.name, i])
			segments.append(
				{"a": a, "b": b, "width": data.get_width(), "route": str(builder.name), "index": i}
			)
		if recovery_count == 0:
			warnings.append("No long low-grade recovery segment: %s" % builder.name)
	_validate_crossings(segments, warnings)
	for jump in jumps:
		_validate_jump(jump, segments, errors, warnings)
	return {"errors": errors, "warnings": warnings}


static func _xz(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z)


static func _height_at(point: Vector2, a: Vector3, b: Vector3) -> float:
	var delta: Vector2 = _xz(b) - _xz(a)
	var t: float = clampf((point - _xz(a)).dot(delta) / delta.length_squared(), 0.0, 1.0)
	return lerpf(a.y, b.y, t)


static func _shared_endpoint(a: Dictionary, b: Dictionary) -> bool:
	for p in [a.a, a.b]:
		for q in [b.a, b.b]:
			if p.distance_to(q) < 0.01:
				return true
	return false


static func _validate_crossings(segments: Array[Dictionary], warnings: Array[String]) -> void:
	for i in range(segments.size()):
		for j in range(i + 1, segments.size()):
			var a: Dictionary = segments[i]
			var b: Dictionary = segments[j]
			if _shared_endpoint(a, b):
				continue
			var point = Geometry2D.segment_intersects_segment(
				_xz(a.a), _xz(a.b), _xz(b.a), _xz(b.b)
			)
			if point != null:
				var height_difference: float = absf(
					_height_at(point, a.a, a.b) - _height_at(point, b.a, b.b)
				)
				if height_difference < MIN_CLEARANCE:
					warnings.append(
						(
							"Low-clearance crossing: %s %s / %s %s"
							% [a.route, a.index, b.route, b.index]
						)
					)
			else:
				# Endpoint proximity is a conservative warning, not a proof of a trap.
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
					_xz(a.a), _xz(b.a), _xz(b.b)
				)
				if (
					_xz(a.a).distance_to(closest) < (float(a.width) + float(b.width)) * 0.5
					and absf(a.a.y - _height_at(closest, b.a, b.b)) < MIN_CLEARANCE
				):
					warnings.append(
						(
							"Possible narrow overlap: %s %s / %s %s"
							% [a.route, a.index, b.route, b.index]
						)
					)


static func _near_track(point: Vector3, segments: Array[Dictionary]) -> bool:
	for segment in segments:
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
			_xz(point), _xz(segment.a), _xz(segment.b)
		)
		if (
			_xz(point).distance_to(closest) <= float(segment.width) * 0.5 + 0.2
			and absf(point.y - _height_at(closest, segment.a, segment.b)) < 0.5
		):
			return true
	return false


static func _validate_jump(
	jump: Dictionary, segments: Array[Dictionary], errors: Array[String], warnings: Array[String]
) -> void:
	if float(jump.width) < MIN_WIDTH:
		errors.append("Jump deck too narrow: %s" % jump.name)
	if not _near_track(jump.start, segments) or not _near_track(jump.finish, segments):
		errors.append("Jump approach or exit is not connected: %s" % jump.name)
	var lip: Vector3 = jump.lip
	var landing: Vector3 = jump.landing
	var gap: float = _xz(lip).distance_to(_xz(landing))
	var impulse: float = jump.impulse
	var discriminant: float = impulse * impulse - 60.0 * (landing.y - lip.y)
	if discriminant < 0.0:
		errors.append("Jump cannot reach landing height: %s" % jump.name)
	else:
		var time: float = (impulse + sqrt(discriminant)) / 30.0
		if time * float(jump.minimum_speed) < gap:
			warnings.append("Minimum-speed jump may be short: %s" % jump.name)
	# Sample the decks against nearby route centerlines. Report possible roofs;
	# actual widths, triangles and dynamic clearance must still be physics tested.
	for deck in [
		[jump.start, jump.approach], [jump.approach, jump.lip], [jump.landing, jump.finish]
	]:
		for step in range(1, 10):
			var p: Vector3 = deck[0].lerp(deck[1], float(step) / 10.0)
			for segment in segments:
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
					_xz(p), _xz(segment.a), _xz(segment.b)
				)
				if _xz(p).distance_to(closest) < (float(segment.width) + float(jump.width)) * 0.5:
					var difference: float = absf(p.y - _height_at(closest, segment.a, segment.b))
					if difference > 0.35 and difference < MIN_CLEARANCE:
						warnings.append(
							(
								"Possible low-clearance jump overlap: %s / %s"
								% [jump.name, segment.route]
							)
						)
						return
