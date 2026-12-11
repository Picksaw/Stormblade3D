extends CharacterBody3D
## Arcade character movement. No vehicle physics, AI or race progression.

const VisualFactory = preload("res://scripts/prototype.gd")

@export_group("Speed")
@export_range(1.0, 100.0, 0.5) var max_speed := 32.0
@export_range(1.0, 100.0, 0.5) var acceleration := 22.0
@export_range(1.0, 100.0, 0.5) var coast_deceleration := 7.0
@export_range(1.0, 150.0, 0.5) var brake_deceleration := 35.0
@export_range(1.0, 100.0, 0.5) var gravity := 30.0
@export_group("Handling")
@export_range(0.1, 6.0, 0.1) var steering_rate := 2.4
@export_range(0.1, 30.0, 0.1) var momentum_response := 6.0
@export_range(0.0, 1.0, 0.05) var high_speed_steering := 0.65
@export_group("Lightning Boost")
@export_range(1.0, 3.0, 0.05) var boost_speed_multiplier := 1.45
@export_range(1.0, 4.0, 0.1) var boost_acceleration_multiplier := 2.0
@export_range(0.1, 10.0, 0.1) var boost_duration := 1.8
@export_range(0.1, 30.0, 0.1) var boost_cooldown := 6.0

var speed := 0.0
var boost_remaining := 0.0
var cooldown_remaining := 0.0
var heading := 0.0
var touch_direction := Vector2.ZERO
var touch_active := false
var paused := false
var visual: Node3D
var cape_left: Node3D
var cape_right: Node3D
var leg_left: Node3D
var leg_right: Node3D
var trail: CPUParticles3D
var animation_time := 0.0
var spawn_position := Vector3(0, 0.15, 29)
var spawn_heading := 0.0


func _ready() -> void:
	floor_snap_length = 0.75
	floor_max_angle = deg_to_rad(50.0)
	_build_visual()
	_build_trail()
	reset_racer()


func _build_visual() -> void:
	# Reuse the original procedural Stormborn; omit the blade in Racing.
	var factory = VisualFactory.new()
	factory._build_hero(false)
	visual = factory.hero
	cape_left = factory.cape_left
	cape_right = factory.cape_right
	leg_left = factory.leg_left
	leg_right = factory.leg_right
	factory.remove_child(visual)
	add_child(visual)
	factory.free()


func _build_trail() -> void:
	trail = CPUParticles3D.new()
	trail.name = "LightningTrail"
	trail.amount = 32
	trail.lifetime = 0.6
	trail.local_coords = false
	trail.direction = Vector3(0, 0.15, 1)
	trail.spread = 18.0
	trail.gravity = Vector3.ZERO
	trail.initial_velocity_min = 1.0
	trail.initial_velocity_max = 3.0
	trail.scale_amount_min = 0.05
	trail.scale_amount_max = 0.14
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.5
	particle_mesh.height = 1.0
	particle_mesh.radial_segments = 4
	particle_mesh.rings = 2
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("79f2ff")
	particle_mesh.material = material
	trail.mesh = particle_mesh
	trail.position = Vector3(0, 0.35, 0.65)
	visual.add_child(trail)


func set_touch_input(value: Vector2, active: bool) -> void:
	touch_direction = value.limit_length(1.0)
	touch_active = active


func set_paused(value: bool) -> void:
	paused = value
	if value:
		set_touch_input(Vector2.ZERO, false)


func set_spawn(point: Vector3, tangent: Vector3) -> void:
	spawn_position = point + Vector3.UP * 0.15
	spawn_heading = atan2(-tangent.x, -tangent.z)
	reset_racer()


func reset_racer() -> void:
	position = spawn_position
	velocity = Vector3.ZERO
	speed = 0.0
	heading = spawn_heading
	boost_remaining = 0.0
	cooldown_remaining = 0.0
	if visual != null:
		visual.rotation.y = heading


func activate_boost() -> bool:
	if paused or cooldown_remaining > 0.0 or boost_remaining > 0.0:
		return false
	boost_remaining = boost_duration
	cooldown_remaining = boost_duration + boost_cooldown
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		set_touch_input(Vector2.ZERO, false)


func _keyboard_input() -> Vector2:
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
	return Vector2(right - left, down - up)


func _physics_process(delta: float) -> void:
	if paused:
		return
	if Input.is_action_just_pressed("storm_boost"):
		activate_boost()
	boost_remaining = maxf(0.0, boost_remaining - delta)
	cooldown_remaining = maxf(0.0, cooldown_remaining - delta)
	var control := touch_direction if touch_active else _keyboard_input()
	var throttle := maxf(0.0, -control.y)
	var brake := maxf(0.0, control.y)
	var boosting := boost_remaining > 0.0
	var speed_limit := max_speed * (boost_speed_multiplier if boosting else 1.0)
	var accel := acceleration * (boost_acceleration_multiplier if boosting else 1.0)
	if brake > 0.0:
		speed = move_toward(speed, 0.0, brake_deceleration * brake * delta)
	elif throttle > 0.0:
		speed = move_toward(speed, speed_limit * throttle, accel * delta)
	else:
		speed = move_toward(speed, 0.0, coast_deceleration * delta)
	var ratio := clampf(speed / max_speed, 0.0, 1.0)
	var turn_scale := lerpf(1.0, high_speed_steering, ratio)
	heading -= control.x * steering_rate * turn_scale * delta * clampf(speed / 3.0, 0.0, 1.0)
	var forward := Vector3(-sin(heading), 0.0, -cos(heading))
	var desired := forward * speed
	var horizontal := Vector2(velocity.x, velocity.z)
	horizontal = horizontal.lerp(
		Vector2(desired.x, desired.z), 1.0 - exp(-momentum_response * delta)
	)
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	velocity.y -= gravity * delta
	move_and_slide()
	visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-12.0 * delta))
	animation_time += delta * (3.5 + speed * 0.4)
	var motion := clampf(speed / 8.0, 0.0, 1.0)
	leg_left.rotation.x = sin(animation_time) * 0.28 * motion
	leg_right.rotation.x = -sin(animation_time) * 0.28 * motion
	cape_left.rotation.y = sin(animation_time * 0.55) * 0.035 * motion
	cape_right.rotation.y = -sin(animation_time * 0.55) * 0.035 * motion
	trail.emitting = speed > 4.0 or boosting
	trail.scale_amount_max = lerpf(0.08, 0.20, ratio) if not boosting else 0.32
	if position.y < -15.0:
		reset_racer()
