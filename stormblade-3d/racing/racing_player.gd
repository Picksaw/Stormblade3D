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
@export_range(0.1, 6.0, 0.1) var steering_rate := 4.2
@export_range(0.1, 30.0, 0.1) var momentum_response := 11.0
@export_range(0.0, 1.0, 0.05) var high_speed_steering := 0.9
@export_range(0.1, 6.0, 0.1) var air_steering_rate := 2.2
@export_range(0.1, 20.0, 0.1) var air_momentum_response := 2.0
@export_range(1.0, 30.0, 0.5) var reverse_max_speed := 10.0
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
var last_safe_position := Vector3.ZERO
var last_safe_heading := 0.0
var has_safe_position := false
var safe_check_timer := 0.0
var route_builders: Array[Node] = []
var recovery_origin := Vector3.ZERO
var recovery_origin_valid := false
var last_recovery_position := Vector3.ZERO
var last_recovery_time := -100000
var recovery_locked := false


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


func configure_recovery(builders: Array[Node]) -> void:
	route_builders = builders.duplicate()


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
	has_safe_position = false
	safe_check_timer = 0.0
	recovery_origin_valid = false
	recovery_locked = false
	last_recovery_time = -100000
	if visual != null:
		visual.rotation.y = heading


func launch_from_jump(direction: Vector3, minimum_speed: float, upward_impulse: float) -> bool:
	# Only launch while genuinely grounded and travelling toward the ramp lip.
	var horizontal := Vector3(velocity.x, 0.0, velocity.z)
	if not paused and is_on_floor() and horizontal.dot(direction) >= minimum_speed:
		velocity.y = maxf(velocity.y, upward_impulse)
		return true
	return false


func _nearest_on_segment(point: Vector3, a: Vector3, b: Vector3) -> Dictionary:
	var delta := Vector2(b.x - a.x, b.z - a.z)
	var length := delta.length()
	if length < 0.01:
		return {}
	var relative := Vector2(point.x - a.x, point.z - a.z)
	var margin := minf(8.0 / length, 0.3)
	var t := clampf(relative.dot(delta) / delta.length_squared(), margin, 1.0 - margin)
	var center := a.lerp(b, t)
	return {"position": center, "direction": (b - a).normalized()}


func _update_safe_position() -> void:
	# Only consider the physical deck currently under the racer, never a nearby
	# road on a different level or across a gap.
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(
		global_position + Vector3.UP * 1.2, global_position - Vector3.UP * 2.0
	)
	ray.exclude = [get_rid()]
	ray.collision_mask = collision_mask
	ray.hit_back_faces = false
	var floor_hit: Dictionary = space.intersect_ray(ray)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.7:
		return
	var body: Node = floor_hit.collider
	var candidate := {}
	# Jump decks are deliberately excluded: a safe landing platform can still
	# strand the racer at an open gap. Keep the last reachable main-route point.
	if body.has_meta("safe_segment_start"):
		return
	var builder: Node = body.get_parent()
	if builder == null or not builder.has_method("get_track_data"):
		return
	var data = builder.call("get_track_data")
	var excluded: PackedInt32Array = builder.get("excluded_segments")
	var best: float = INF
	for i in range(data.get_point_count()):
		if excluded.has(i):
			continue
		var segment: Dictionary = data.get_segment(i)
		var start: Vector3 = segment.start
		var finish: Vector3 = segment.end
		var horizontal_length: float = Vector2(finish.x - start.x, finish.z - start.z).length()
		# Require a long, nearly level route section with room to recover.
		if horizontal_length < 24.0 or absf(finish.y - start.y) / horizontal_length > 0.06:
			continue
		var proposal: Dictionary = _nearest_on_segment(floor_hit.position, start, finish)
		if proposal.is_empty():
			continue
		var p: Vector3 = proposal.position
		var distance: float = p.distance_squared_to(floor_hit.position)
		if distance < best:
			best = distance
			candidate = proposal

	if candidate.is_empty() or best > 225.0:
		return
	var confirmed: Dictionary = _verify_recovery_candidate(builder, candidate)
	if confirmed.is_empty():
		return
	last_safe_position = confirmed.position
	last_safe_heading = confirmed.heading
	has_safe_position = true


func _verify_recovery_candidate(builder: Node, candidate: Dictionary) -> Dictionary:
	var center: Vector3 = candidate.position
	var space := get_world_3d().direct_space_state
	var verify := PhysicsRayQueryParameters3D.create(
		center + Vector3.UP * 1.0, center - Vector3.UP * 1.0
	)
	verify.exclude = [get_rid()]
	verify.collision_mask = collision_mask
	verify.hit_back_faces = false
	var confirmed: Dictionary = space.intersect_ray(verify)
	if confirmed.is_empty() or confirmed.normal.y < 0.9:
		return {}
	var body: Node = confirmed.collider
	if body.get_parent() != builder or absf(confirmed.position.y - center.y) > 0.3:
		return {}
	var candidate_position: Vector3 = confirmed.position + Vector3.UP * 0.2
	var shape_node: CollisionShape3D = get_node("CollisionShape3D")
	var clearance := PhysicsShapeQueryParameters3D.new()
	clearance.shape = shape_node.shape
	clearance.transform = Transform3D(Basis.IDENTITY, candidate_position + shape_node.position)
	clearance.exclude = [get_rid()]
	clearance.collision_mask = collision_mask
	if not space.intersect_shape(clearance, 1).is_empty():
		return {}
	var tangent: Vector3 = candidate.direction
	return {"position": candidate_position, "heading": atan2(-tangent.x, -tangent.z)}


func _find_recovery(origin: Vector3, avoid_recent: bool) -> Dictionary:
	# Search only explicitly registered connected main-route builders, never jump
	# decks. Candidates are inset from ends and tested against actual collision.
	var best: Dictionary = {}
	var best_distance := INF
	for builder in route_builders:
		if not is_instance_valid(builder):
			continue
		var data = builder.call("get_track_data")
		var excluded: PackedInt32Array = builder.get("excluded_segments")
		for i in range(data.get_point_count()):
			if excluded.has(i):
				continue
			var segment: Dictionary = data.get_segment(i)
			var a: Vector3 = segment.start
			var b: Vector3 = segment.end
			var length: float = Vector2(b.x - a.x, b.z - a.z).length()
			if length < 24.0 or absf(b.y - a.y) / length > 0.06:
				continue
			# Include further points on the same long segment if a recent point
			# repeatedly failed, rather than always choosing the same projection.
			var probes: Array[Vector3] = [origin]
			if avoid_recent:
				var direction: Vector3 = (b - a).normalized()
				probes.append(origin + direction * 20.0)
				probes.append(origin - direction * 20.0)
			for probe in probes:
				var proposal: Dictionary = _nearest_on_segment(probe, a, b)
				if proposal.is_empty():
					continue
				var p: Vector3 = proposal.position
				if avoid_recent and p.distance_to(last_recovery_position) < 12.0:
					continue
				var distance: float = p.distance_squared_to(origin)
				if distance >= best_distance:
					continue
				var verified: Dictionary = _verify_recovery_candidate(builder, proposal)
				if not verified.is_empty():
					best = verified
					best_distance = distance
	return best


func recover_to_safe() -> void:
	# Preserve cooldown and progress. A quick repeated recovery tries a different
	# verified route location; do not continuously teleport the player.
	var now: int = Time.get_ticks_msec()
	var repeated: bool = now - last_recovery_time < 8000
	var origin: Vector3 = recovery_origin if recovery_origin_valid else global_position
	var candidate: Dictionary = _find_recovery(origin, repeated)
	if candidate.is_empty() and repeated:
		candidate = _find_recovery(origin, false)
	if not candidate.is_empty():
		global_position = candidate.position
		heading = candidate.heading
	elif has_safe_position:
		global_position = last_safe_position
		heading = last_safe_heading
	else:
		global_position = spawn_position
		heading = spawn_heading
	last_recovery_position = global_position
	last_recovery_time = now
	recovery_locked = true
	velocity = Vector3.ZERO
	speed = 0.0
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
	var throttle: float = maxf(0.0, -control.y)
	var brake: float = maxf(0.0, control.y)
	var boosting: bool = boost_remaining > 0.0
	var grounded: bool = is_on_floor()
	var speed_limit: float = max_speed * (boost_speed_multiplier if boosting else 1.0)
	var accel: float = acceleration * (boost_acceleration_multiplier if boosting else 1.0)
	if brake > 0.0:
		if speed > 0.0:
			speed = move_toward(speed, 0.0, brake_deceleration * brake * delta)
		else:
			speed = move_toward(speed, -reverse_max_speed * brake, acceleration * brake * delta)
	elif throttle > 0.0:
		speed = move_toward(speed, speed_limit * throttle, accel * delta)
	elif grounded:
		speed = move_toward(speed, 0.0, coast_deceleration * delta)
	var ratio: float = clampf(absf(speed) / max_speed, 0.0, 1.0)
	var turn_scale: float = lerpf(1.0, high_speed_steering, ratio)
	var turn_rate: float = steering_rate if grounded else air_steering_rate
	var travel_sign: float = -1.0 if speed < 0.0 else 1.0
	heading -= (
		control.x
		* turn_rate
		* turn_scale
		* delta
		* clampf(absf(speed) / 3.0, 0.0, 1.0)
		* travel_sign
	)
	var forward := Vector3(-sin(heading), 0.0, -cos(heading))
	var desired := forward * speed
	var horizontal := Vector2(velocity.x, velocity.z)
	var response: float = momentum_response if grounded else air_momentum_response
	horizontal = horizontal.lerp(Vector2(desired.x, desired.z), 1.0 - exp(-response * delta))
	velocity.x = horizontal.x
	velocity.z = horizontal.y
	velocity.y -= gravity * delta
	move_and_slide()
	visual.rotation.y = lerp_angle(visual.rotation.y, heading, 1.0 - exp(-12.0 * delta))
	animation_time += delta * (3.5 + speed * 0.4)
	var motion := clampf(absf(speed) / 8.0, 0.0, 1.0)
	leg_left.rotation.x = sin(animation_time) * 0.28 * motion
	leg_right.rotation.x = -sin(animation_time) * 0.28 * motion
	cape_left.rotation.y = sin(animation_time * 0.55) * 0.035 * motion
	cape_right.rotation.y = -sin(animation_time * 0.55) * 0.035 * motion
	trail.emitting = absf(speed) > 4.0 or boosting
	trail.scale_amount_max = lerpf(0.08, 0.20, ratio) if not boosting else 0.32
	safe_check_timer -= delta
	if (
		is_on_floor()
		and recovery_locked
		and global_position.distance_to(last_recovery_position) > 8.0
	):
		recovery_locked = false
	if is_on_floor() and not recovery_locked:
		recovery_origin = global_position
		recovery_origin_valid = true
	if is_on_floor() and not recovery_locked and safe_check_timer <= 0.0:
		_update_safe_position()
		safe_check_timer = 0.2
	if global_position.y < -15.0:
		recover_to_safe()
