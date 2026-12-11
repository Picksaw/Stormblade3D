extends Control
## Lightweight vector map derived from the same centerlines and jump definitions as geometry.

const Expansion = preload("res://racing/storm_grid_expansion.gd")

var racer
var segments: Array[Dictionary] = []
var jump_markers: Array[Vector2] = []
var world_bounds := Rect2()
var local_view := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func configure(main_track, expansion, player) -> void:
	racer = player
	segments.clear()
	jump_markers.clear()
	_add_track(main_track)
	_add_track(expansion.get_node("ExtendedCourse"))
	var outer: Node = expansion.get_node_or_null("OuterCourse")
	if outer != null:
		_add_track(outer)
	for jump in Expansion.JUMPS:
		_add_line(jump.start, jump.approach, "ramp")
		_add_line(jump.approach, jump.lip, "ramp")
		_add_line(jump.lip, jump.landing, "gap")
		_add_line(jump.landing, jump.finish, "ramp")
		jump_markers.append(Vector2(jump.lip.x, jump.lip.z))
	var first: Vector2 = segments[0].a
	world_bounds = Rect2(first, Vector2.ZERO)
	for line in segments:
		world_bounds = world_bounds.expand(line.a).expand(line.b)
	queue_redraw()


func _add_track(track) -> void:
	var data = track.get_track_data()
	for i in range(data.get_point_count()):
		if track.excluded_segments.has(i):
			continue
		var segment: Dictionary = data.get_segment(i)
		_add_line(segment.start, segment.end, "track")


func _add_line(a: Vector3, b: Vector3, kind: String) -> void:
	segments.append({"a": Vector2(a.x, a.z), "b": Vector2(b.x, b.z), "kind": kind})


func toggle_zoom() -> void:
	local_view = not local_view
	queue_redraw()


func _process(_delta: float) -> void:
	if racer != null:
		queue_redraw()


func _draw() -> void:
	if racer == null or segments.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.04, 0.1, 0.83))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.47, 0.95, 1.0, 0.4), false, 1.0)
	var inset := Rect2(Vector2(8, 18), size - Vector2(16, 26))
	var player_pos := Vector2(racer.global_position.x, racer.global_position.z)
	var view := world_bounds.grow(35.0)
	if local_view:
		view = Rect2(player_pos - Vector2(130, 130), Vector2(260, 260))
	var scale_factor: float = minf(
		inset.size.x / maxf(view.size.x, 1.0), inset.size.y / maxf(view.size.y, 1.0)
	)
	var center: Vector2 = inset.get_center()
	for line in segments:
		var a: Vector2 = center + (line.a - view.get_center()) * scale_factor
		var b: Vector2 = center + (line.b - view.get_center()) * scale_factor
		var clipped: PackedVector2Array = _clip(a, b, inset)
		if clipped.size() < 2:
			continue
		var color := Color("527a9e")
		if line.kind == "ramp":
			color = Color("79f2ff")
		elif line.kind == "gap":
			color = Color("ffd166")
		_draw_segment(clipped[0], clipped[1], color, line.kind == "gap")
	for marker in jump_markers:
		var point: Vector2 = center + (marker - view.get_center()) * scale_factor
		if inset.has_point(point):
			draw_circle(point, 2.5, Color("ffd166"))
	var p: Vector2 = center + (player_pos - view.get_center()) * scale_factor
	if inset.has_point(p):
		var forward := Vector2(-sin(racer.heading), -cos(racer.heading))
		var side := Vector2(-forward.y, forward.x)
		draw_colored_polygon(
			PackedVector2Array(
				[p + forward * 6, p - forward * 4 + side * 3.5, p - forward * 4 - side * 3.5]
			),
			Color("79f2ff")
		)
	var font: Font = ThemeDB.fallback_font
	draw_string(
		font,
		Vector2(8, 13),
		"LOCAL · M" if local_view else "WORLD · M",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		10,
		Color("bfe9ff")
	)


func _draw_segment(a: Vector2, b: Vector2, color: Color, dashed: bool) -> void:
	if not dashed:
		draw_line(a, b, color, 2.0, true)
		return
	for i in range(0, 8, 2):
		draw_line(a.lerp(b, float(i) / 8.0), a.lerp(b, float(i + 1) / 8.0), color, 1.5, true)


func _clip(a: Vector2, b: Vector2, rect: Rect2) -> PackedVector2Array:
	# Liang-Barsky: avoid drawing long off-map route segments over controls.
	var delta := b - a
	var low := 0.0
	var high := 1.0
	for boundary in [
		[-delta.x, a.x - rect.position.x],
		[delta.x, rect.end.x - a.x],
		[-delta.y, a.y - rect.position.y],
		[delta.y, rect.end.y - a.y]
	]:
		var p: float = boundary[0]
		var q: float = boundary[1]
		if is_zero_approx(p):
			if q < 0.0:
				return PackedVector2Array()
		else:
			var t: float = q / p
			if p < 0.0:
				low = maxf(low, t)
			else:
				high = minf(high, t)
			if low > high:
				return PackedVector2Array()
	return PackedVector2Array([a + delta * low, a + delta * high])
