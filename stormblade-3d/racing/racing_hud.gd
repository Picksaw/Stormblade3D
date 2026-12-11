extends Control

signal steering_changed(value: Vector2, active: bool)
signal boost_requested
signal pause_requested
signal camera_requested
signal reset_requested

const Minimap = preload("res://racing/racing_minimap.gd")

var racer
var minimap
var active_touch := -1
var stick_origin := Vector2.ZERO
var stick_position := Vector2.ZERO
var boost_rect := Rect2()
var pause_rect := Rect2()
var camera_rect := Rect2()
var reset_rect := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)


func configure_minimap(main_track, expansion) -> void:
	minimap = Minimap.new()
	minimap.size = Vector2(210, 150)
	add_child(minimap)
	minimap.configure(main_track, expansion, racer)


func _process(_delta: float) -> void:
	if minimap != null:
		var safe: Rect2 = _safe_rect()
		minimap.size = Vector2(minf(210.0, safe.size.x * 0.35), minf(150.0, safe.size.y * 0.28))
		minimap.position = Vector2(safe.end.x - minimap.size.x - 16.0, safe.position.y + 68.0)
	queue_redraw()


func _safe_rect() -> Rect2:
	var visible: Vector2 = get_viewport_rect().size
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if window_size.x <= 0 or window_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, visible)
	var scale_factor := visible / window_size
	return (
		Rect2(Vector2(safe.position) * scale_factor, Vector2(safe.size) * scale_factor)
		. intersection(Rect2(Vector2.ZERO, visible))
	)


func _draw() -> void:
	if racer == null:
		return
	var safe := _safe_rect()
	var font: Font = ThemeDB.fallback_font
	var cyan := Color("79f2ff")
	var left := safe.position + Vector2(20, 24)
	draw_string(font, left, "STORM GRID / MOVEMENT TEST", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, cyan)
	draw_string(
		font,
		left + Vector2(0, 22),
		"SPEED %03d" % int(racer.speed),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		16,
		Color("c9fbff")
	)
	var state: String = (
		"READY" if racer.cooldown_remaining <= 0.0 else "%.1fs" % racer.cooldown_remaining
	)
	draw_string(
		font, left + Vector2(0, 42), "BOOST " + state, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, cyan
	)
	var top := safe.position.y + 16.0
	var right := safe.end.x - 16.0
	pause_rect = Rect2(right - 74, top, 74, 44)
	camera_rect = Rect2(right - 166, top, 84, 44)
	reset_rect = Rect2(right - 250, top, 76, 44)
	boost_rect = Rect2(right - 112, safe.end.y - 100, 100, 76)
	_button(pause_rect, "RESUME" if racer.paused else "PAUSE", font)
	_button(camera_rect, "CAMERA", font)
	_button(reset_rect, "RESET", font)
	_button(boost_rect, "BOOST\n" + state, font)
	var hint := Vector2(safe.position.x + 78, safe.end.y - 78)
	var center := stick_origin if active_touch >= 0 else hint
	draw_arc(center, 50, 0, TAU, 40, Color(cyan, 0.35), 2.0, true)
	if active_touch >= 0:
		draw_circle(stick_position, 19, Color(cyan, 0.35))
	else:
		draw_string(font, hint + Vector2(-27, 4), "STEER", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, cyan)
	if racer.paused:
		draw_string(font, safe.get_center(), "PAUSED", HORIZONTAL_ALIGNMENT_CENTER, 120, 22, cyan)


func _button(rect: Rect2, title: String, font: Font) -> void:
	draw_rect(rect, Color(0.03, 0.07, 0.14, 0.8))
	draw_rect(rect, Color(0.47, 0.95, 1.0, 0.45), false, 1.0)
	var lines := title.split("\n")
	for i in range(lines.size()):
		var width := font.get_string_size(lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		draw_string(
			font,
			Vector2(rect.position.x + (rect.size.x - width) * 0.5, rect.position.y + 24 + i * 17),
			lines[i],
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			12,
			Color("79f2ff")
		)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		if minimap != null:
			minimap.toggle_zoom()
	if event is InputEventScreenTouch:
		if event.pressed:
			if minimap != null and minimap.get_rect().has_point(event.position):
				minimap.toggle_zoom()
			elif pause_rect.has_point(event.position):
				_release_stick()
				pause_requested.emit()
			elif camera_rect.has_point(event.position):
				camera_requested.emit()
			elif reset_rect.has_point(event.position):
				_release_stick()
				reset_requested.emit()
			elif boost_rect.has_point(event.position):
				boost_requested.emit()
			elif (
				not racer.paused
				and active_touch < 0
				and event.position.x < get_viewport_rect().size.x * 0.5
			):
				active_touch = event.index
				stick_origin = event.position
				stick_position = event.position
				steering_changed.emit(Vector2.ZERO, true)
		elif event.index == active_touch:
			_release_stick()
	elif event is InputEventScreenDrag and event.index == active_touch:
		var delta: Vector2 = (event.position - stick_origin).limit_length(50.0)
		stick_position = stick_origin + delta
		steering_changed.emit(delta / 50.0, true)


func _release_stick() -> void:
	active_touch = -1
	steering_changed.emit(Vector2.ZERO, false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_stick()
