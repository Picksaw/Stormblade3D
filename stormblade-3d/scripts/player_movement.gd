extends Node

# Arena units and seconds; these values are exposed on the Movement node.
@export_range(0.1, 30.0, 0.1) var max_speed := 4.0
@export_range(0.1, 200.0, 0.1) var acceleration := 30.0
@export_range(0.1, 200.0, 0.1) var deceleration := 38.0
@export_range(0.1, 40.0, 0.1) var facing_response := 14.0
@export_range(0.0, 0.5, 0.01) var touch_deadzone := 0.08
@export var arena_half_extents := Vector2(11.0, 13.0)

var velocity := Vector2.ZERO
var touch_direction := Vector2.ZERO
var paused := false
var hero: Node3D
var cape_left: Node3D
var cape_right: Node3D
var leg_left: Node3D
var leg_right: Node3D
var motion_time := 0.0


func configure(
	player: Node3D, left_cape: Node3D, right_cape: Node3D, left_leg: Node3D, right_leg: Node3D
) -> void:
	hero = player
	cape_left = left_cape
	cape_right = right_cape
	leg_left = left_leg
	leg_right = right_leg


func set_touch_direction(value: Vector2) -> void:
	# A radial dead zone avoids drift without sacrificing analog control.
	var limited := value.limit_length(1.0)
	var magnitude := limited.length()
	if magnitude <= touch_deadzone:
		touch_direction = Vector2.ZERO
	else:
		touch_direction = (
			limited.normalized() * ((magnitude - touch_deadzone) / (1.0 - touch_deadzone))
		)


func set_paused(value: bool) -> void:
	paused = value
	if paused:
		clear_motion()


func clear_motion() -> void:
	touch_direction = Vector2.ZERO
	velocity = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		clear_motion()


func _physics_process(delta: float) -> void:
	if paused or hero == null:
		return
	step_movement(get_movement_input(), delta)


func get_movement_input() -> Vector2:
	# Touch has priority while deflected. Both paths feed the same movement step.
	if touch_direction.length_squared() > 0.0:
		return touch_direction
	# Keep Godot's built-in arrow/gamepad actions alongside physical WASD actions.
	# Max rather than addition avoids doubling an axis when both keys are held.
	var left := maxf(
		Input.get_action_strength("ui_left"), Input.get_action_strength("storm_move_left")
	)
	var right := maxf(
		Input.get_action_strength("ui_right"), Input.get_action_strength("storm_move_right")
	)
	var up := maxf(Input.get_action_strength("ui_up"), Input.get_action_strength("storm_move_up"))
	var down := maxf(
		Input.get_action_strength("ui_down"), Input.get_action_strength("storm_move_down")
	)
	return Vector2(right - left, down - up).limit_length(1.0)


func step_movement(input_dir: Vector2, delta: float) -> void:
	# The input is capped, not normalized, so partial stick deflection stays analog.
	input_dir = input_dir.limit_length(1.0)
	var rate := acceleration if input_dir.length_squared() > 0.0 else deceleration
	velocity = velocity.move_toward(input_dir * max_speed, rate * delta)
	var previous := hero.position
	var proposed := previous + Vector3(velocity.x, 0.0, velocity.y) * delta
	var bounds := Vector2(absf(arena_half_extents.x), absf(arena_half_extents.y))
	hero.position = Vector3(
		clampf(proposed.x, -bounds.x, bounds.x), previous.y, clampf(proposed.z, -bounds.y, bounds.y)
	)
	# Remove only blocked velocity, preserving smooth motion along the boundary.
	if hero.position.x != proposed.x:
		velocity.x = 0.0
	if hero.position.z != proposed.z:
		velocity.y = 0.0
	if input_dir.length_squared() > 0.0:
		var target := atan2(-input_dir.x, -input_dir.y)
		var weight := 1.0 - exp(-facing_response * delta)
		hero.rotation.y = lerp_angle(hero.rotation.y, target, weight)
	var actual_speed := (
		Vector2(hero.position.x - previous.x, hero.position.z - previous.z).length() / delta
		if delta > 0.0
		else 0.0
	)
	motion_time += delta * (3.5 + actual_speed * 2.0)
	var amount := clampf(actual_speed / max_speed, 0.0, 1.0)
	leg_left.rotation.x = sin(motion_time) * 0.28 * amount
	leg_right.rotation.x = -sin(motion_time) * 0.28 * amount
	cape_left.rotation.y = sin(motion_time * 0.55) * 0.035 * amount
	cape_right.rotation.y = -sin(motion_time * 0.55) * 0.035 * amount
