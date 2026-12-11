extends Control

signal move_changed(value: Vector2)
signal camera_changed(perspective: bool)
signal pause_changed(value: bool)

const CYAN := Color("79f2ff")
const MUTED := Color("85a9c4")
const DARK := Color(0.035, 0.07, 0.14, 0.80)
var active_touch := -1
var stick_center := Vector2.ZERO
var stick_point := Vector2.ZERO
var perspective := false
var paused := false
var camera_rect := Rect2()
var pause_rect := Rect2()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	resized.connect(queue_redraw)


func _safe_rect() -> Rect2:
	var visible := get_viewport_rect().size
	var window_size := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window_size.x <= 0 or window_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Rect2(Vector2.ZERO, visible)
	var scale_factor := visible / window_size
	var result := Rect2(Vector2(safe.position) * scale_factor, Vector2(safe.size) * scale_factor)
	return result.intersection(Rect2(Vector2.ZERO, visible))


func _draw() -> void:
	var safe := _safe_rect()
	var top := safe.position + Vector2(20, 16)
	var right := safe.end.x - 20.0
	var font := ThemeDB.fallback_font
	draw_string(
		font, top + Vector2(0, 26), "STORM GRID", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color("c9fbff")
	)
	draw_string(
		font,
		top + Vector2(0, 45),
		"VISUAL PROTOTYPE  /  NO SCORE OR HEALTH",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		MUTED
	)
	draw_string(
		font,
		top + Vector2(0, 62),
		"MOVE: WASD / ARROWS / TOUCH  ·  C: CAMERA  ·  ESC: PAUSE",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		11,
		MUTED
	)
	pause_rect = Rect2(right - 72, top.y, 72, 42)
	camera_rect = Rect2(right - 240, top.y, 158, 42)
	_draw_button(camera_rect, "PERSPECTIVE" if perspective else "OVERHEAD", font)
	_draw_button(pause_rect, "RESUME" if paused else "PAUSE", font)
	if paused:
		var center := safe.get_center()
		draw_rect(Rect2(center - Vector2(115, 40), Vector2(230, 80)), DARK)
		draw_rect(Rect2(center - Vector2(115, 40), Vector2(230, 80)), Color(CYAN, 0.35), false, 1.0)
		draw_string(
			font, center + Vector2(-35, 5), "PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, CYAN
		)
	if active_touch >= 0:
		draw_circle(stick_center, 55, Color(0.08, 0.18, 0.27, 0.40))
		draw_arc(stick_center, 55, 0, TAU, 48, Color(CYAN, 0.35), 2.0, true)
		draw_circle(stick_point, 22, Color(CYAN, 0.35))
		draw_arc(stick_point, 22, 0, TAU, 32, Color(CYAN, 0.75), 2.0, true)
	else:
		var hint := Vector2(safe.position.x + 78, safe.end.y - 78)
		draw_arc(hint, 40, 0, TAU, 48, Color(CYAN, 0.18), 2.0, true)
		draw_string(
			font,
			hint + Vector2(-20, 5),
			"MOVE",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			11,
			Color(CYAN, 0.45)
		)


func _draw_button(rect: Rect2, text: String, font: Font) -> void:
	draw_rect(rect, DARK)
	draw_rect(rect, Color(CYAN, 0.35), false, 1.0)
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	draw_string(
		font,
		Vector2(rect.position.x + (rect.size.x - text_width) / 2.0, rect.position.y + 26),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		12,
		CYAN
	)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_C:
			_toggle_camera()
		elif event.keycode == KEY_P or event.keycode == KEY_ESCAPE:
			_toggle_pause()
	if event is InputEventScreenTouch:
		if event.pressed:
			if pause_rect.has_point(event.position):
				_toggle_pause()
			elif camera_rect.has_point(event.position):
				_toggle_camera()
			elif (
				not paused
				and active_touch < 0
				and event.position.x < get_viewport_rect().size.x * 0.5
				and event.position.y > get_viewport_rect().size.y * 0.45
			):
				active_touch = event.index
				stick_center = event.position
				stick_point = event.position
				move_changed.emit(Vector2.ZERO)
				queue_redraw()
		elif event.index == active_touch:
			_release_stick()
	elif event is InputEventScreenDrag and event.index == active_touch:
		var displacement: Vector2 = event.position - stick_center
		stick_point = stick_center + displacement.limit_length(55.0)
		move_changed.emit(displacement.limit_length(55.0) / 55.0)
		queue_redraw()


func _toggle_camera() -> void:
	perspective = not perspective
	camera_changed.emit(perspective)
	queue_redraw()


func _toggle_pause() -> void:
	paused = not paused
	_release_stick()
	pause_changed.emit(paused)
	queue_redraw()


func _release_stick() -> void:
	active_touch = -1
	move_changed.emit(Vector2.ZERO)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_release_stick()
