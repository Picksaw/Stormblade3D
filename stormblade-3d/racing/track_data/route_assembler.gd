extends RefCounted
## Deterministic, bounded variation of a hand-authored open route. All coordinates
## share the builder's local space. This is not a general-purpose track solver.

const WIDTH := 14.0
const CLEARANCE := 5.0
const MAX_GRADE := 0.22


static func assemble(template: Array, obstacles: Array, seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for attempt in range(9):
		var points := PackedVector3Array(template)
		# Fixed endpoints guarantee the authored connections. The last attempt
		# uses the unchanged template and is subject to the same checks.
		if attempt < 8:
			for i in range(1, points.size() - 1):
				var previous: Vector3 = template[i - 1]
				var following: Vector3 = template[i + 1]
				var tangent := (
					Vector2(following.x - previous.x, following.z - previous.z).normalized()
				)
				var offset := Vector2(-tangent.y, tangent.x) * rng.randf_range(-2.0, 2.0)
				points[i] += Vector3(offset.x, 0.0, offset.y)
		var errors: Array[String] = validate(points, obstacles)
		if errors.is_empty():
			return {
				"points": points,
				"modules": describe_modules(points),
				"seed": seed_value,
				"attempt": attempt
			}
	return {}


static func describe_modules(points: PackedVector3Array) -> Array[Dictionary]:
	var modules: Array[Dictionary] = []
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var tangent := (b - a).normalized()
		var kind := "level" if absf(b.y - a.y) < 0.1 else "grade"
		(
			modules
			. append(
				{
					"type": kind,
					"entry": a,
					"exit": b,
					"orientation": Vector3(tangent.x, 0.0, tangent.z).normalized(),
					"entry_elevation": a.y,
					"exit_elevation": b.y,
					"width": WIDTH,
					"collision": "one_sided_track_surface",
					"clearance": CLEARANCE,
					"compatible_next": ["level", "grade"],
				}
			)
		)
	return modules


static func validate(points: PackedVector3Array, obstacles: Array) -> Array[String]:
	var errors: Array[String] = []
	if points.size() < 3:
		errors.append("Route requires at least three points")
		return errors
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var horizontal := Vector2(b.x - a.x, b.z - a.z).length()
		if not a.is_finite() or not b.is_finite() or horizontal < 20.0:
			errors.append("Short or invalid module %d" % i)
			continue
		if absf(b.y - a.y) / horizontal > MAX_GRADE:
			errors.append("Excessive module grade %d" % i)
		if i > 0:
			var previous := points[i] - points[i - 1]
			var prev2 := Vector2(previous.x, previous.z).normalized()
			var next2 := Vector2(b.x - a.x, b.z - a.z).normalized()
			if prev2.dot(next2) < -0.35:
				errors.append("Unsafe acute reversal at module %d" % i)
		for j in range(i + 2, points.size() - 1):
			if _conflicts(a, b, points[j], points[j + 1]):
				errors.append("Overlapping modules %d and %d" % [i, j])
		for path in obstacles:
			for j in range(path.size() - 1):
				var c: Vector3 = path[j]
				var d: Vector3 = path[j + 1]
				# Shared authored junction is intentional; all other near contacts
				# are rejected unless entire elevation ranges provide clearance.
				if (
					a.distance_to(c) < 0.01
					or a.distance_to(d) < 0.01
					or b.distance_to(c) < 0.01
					or b.distance_to(d) < 0.01
				):
					if _junction_overlap(a, b, c, d):
						errors.append("Module %d overlaps its junction" % i)
					continue
				if _conflicts(a, b, c, d):
					errors.append("Module %d conflicts with existing route %d" % [i, j])
	return errors


static func _junction_overlap(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> bool:
	var shared := a if a.distance_to(c) < 0.01 or a.distance_to(d) < 0.01 else b
	var end_a := b if shared == a else a
	var end_b := d if shared == c else c
	var direction_a := Vector2(end_a.x - shared.x, end_a.z - shared.z).normalized()
	var direction_b := Vector2(end_b.x - shared.x, end_b.z - shared.z).normalized()
	return direction_a.dot(direction_b) > 0.85


static func _conflicts(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> bool:
	var aa := Vector2(a.x, a.z)
	var bb := Vector2(b.x, b.z)
	var cc := Vector2(c.x, c.z)
	var dd := Vector2(d.x, d.z)
	var distance := INF
	if Geometry2D.segment_intersects_segment(aa, bb, cc, dd) != null:
		distance = 0.0
	else:
		for pair in [[aa, cc, dd], [bb, cc, dd], [cc, aa, bb], [dd, aa, bb]]:
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(
				pair[0], pair[1], pair[2]
			)
			distance = minf(distance, pair[0].distance_to(closest))
	if distance >= WIDTH * 3.0 + 2.0:
		return false
	# Conservative interval check: can reject a safe bridge, never labels one
	# safe based solely on the height at a single centerline sample.
	var low_a := minf(a.y, b.y)
	var high_a := maxf(a.y, b.y)
	var low_b := minf(c.y, d.y)
	var high_b := maxf(c.y, d.y)
	return maxf(low_a, low_b) - minf(high_a, high_b) < CLEARANCE
