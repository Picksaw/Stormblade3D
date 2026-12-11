extends Camera3D

@export_range(1.0, 30.0, 0.1) var follow_distance := 7.5
@export_range(1.0, 20.0, 0.1) var follow_height := 4.5
@export_range(0.1, 20.0, 0.1) var follow_response := 8.0
@export_range(0.1, 20.0, 0.1) var rotation_response := 6.0
@export_range(40.0, 100.0, 1.0) var base_fov := 62.0
@export_range(0.0, 25.0, 1.0) var speed_fov_gain := 9.0
@export_range(0.0, 15.0, 1.0) var boost_fov_gain := 4.0
@export_range(0.0, 5.0, 0.1) var speed_lag := 1.5

var racer
var camera_heading := 0.0
var overhead := false


func configure(target: CharacterBody3D) -> void:
	racer = target
	camera_heading = racer.heading
	_snap()


func toggle_view() -> void:
	overhead = not overhead
	_snap()


func _snap() -> void:
	if racer == null:
		return
	camera_heading = racer.heading
	position = _desired_position()
	_aim()


func _desired_position() -> Vector3:
	var target: Vector3 = racer.global_position
	if overhead:
		return target + Vector3(0, 24, 0.01)
	var ratio := clampf(absf(racer.speed) / racer.max_speed, 0.0, 1.0)
	var backward := Vector3(sin(camera_heading), 0, cos(camera_heading))
	return target + backward * (follow_distance + speed_lag * ratio) + Vector3.UP * follow_height


func _aim() -> void:
	var target: Vector3 = racer.global_position + Vector3.UP * 0.5
	look_at(target, Vector3.FORWARD if overhead else Vector3.UP)


func _physics_process(delta: float) -> void:
	if racer == null or racer.paused:
		return
	camera_heading = lerp_angle(
		camera_heading, racer.heading, 1.0 - exp(-rotation_response * delta)
	)
	var desired: Vector3 = _desired_position()
	var origin: Vector3 = racer.global_position + Vector3.UP * 0.7
	# Keep the camera in front of track geometry instead of clipping through it.
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, desired)
	query.exclude = [racer.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		desired = hit.position + hit.normal * 0.25
	global_position = global_position.lerp(desired, 1.0 - exp(-follow_response * delta))
	_aim()
	var ratio := clampf(absf(racer.speed) / racer.max_speed, 0.0, 1.0)
	var target_fov := base_fov + speed_fov_gain * ratio
	if racer.boost_remaining > 0.0:
		target_fov += boost_fov_gain
	fov = lerpf(fov, target_fov, 1.0 - exp(-4.0 * delta))
