extends SceneTree
## Physics integration check. Run with --headless; requires a working Godot 4.4 project.

const RaceScene = preload("res://racing/racing_test.tscn")
var failed := false


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _run() -> void:
	var scene := RaceScene.instantiate()
	root.add_child(scene)
	var racer: CharacterBody3D = scene.get_node("Racer")
	var track: Node3D = scene.get_node("StormGridTrack")
	var body: StaticBody3D = track.get_node("CourseCollision")
	var collision: CollisionShape3D = body.get_node("CollisionShape3D")
	var shape: ConcavePolygonShape3D = collision.shape
	var capsule: CollisionShape3D = racer.get_node("CollisionShape3D")
	_check(capsule.shape is CapsuleShape3D and not capsule.disabled, "Racer capsule missing")
	_check((racer.collision_mask & body.collision_layer) != 0, "Racer cannot see track layer")
	_check(not shape.backface_collision, "Expected one-sided track collision")
	var faces: PackedVector3Array = shape.get_faces()
	_check(faces.size() > 0 and faces.size() % 3 == 0, "Track faces missing")
	for i in range(0, faces.size(), 3):
		# Godot 4.4 Face3 uses CLOCKWISE: (a - c).cross(a - b).
		var normal: Vector3 = (faces[i] - faces[i + 2]).cross(faces[i] - faces[i + 1])
		_check(normal.y > 0.0, "Collision triangle points down or is degenerate")
	await physics_frame
	var spawn: Vector3 = racer.global_position
	var query := PhysicsRayQueryParameters3D.create(spawn + Vector3.UP, spawn - Vector3.UP * 2.0)
	query.exclude = [racer.get_rid()]
	query.hit_back_faces = false
	var hit: Dictionary = scene.get_world_3d().direct_space_state.intersect_ray(query)
	_check(not hit.is_empty(), "No front-facing collision below spawn")
	if not hit.is_empty():
		_check(spawn.y > hit.position.y, "Racer starts below collision surface")
	for i in range(90):
		await physics_frame
	_check(racer.is_on_floor(), "Racer did not settle on the flat start")
	_check(racer.global_position.y > -1.0, "Racer fell through start")
	var start_z: float = racer.global_position.z
	Input.action_press("storm_move_up")
	for i in range(45):
		await physics_frame
	Input.action_release("storm_move_up")
	_check(racer.global_position.z < start_z - 1.0, "Racer did not move forward")
	_check(racer.is_on_floor(), "Racer lost contact during flat forward movement")
	var before_steering: Vector3 = racer.global_position
	Input.action_press("storm_move_up")
	Input.action_press("storm_move_right")
	for i in range(12):
		await physics_frame
	Input.action_release("storm_move_up")
	Input.action_release("storm_move_right")
	_check(racer.global_position.x > before_steering.x + 0.01, "Racer did not steer right")
	_check(racer.is_on_floor(), "Racer lost contact while steering")
	# Test a centered placement on the existing ascending segment, not a new ramp.
	var data = track.get_track_data()
	var segment: Dictionary = data.get_segment(1)
	var ramp: Dictionary = data.sample(segment.start_distance + segment.length * 0.3)
	racer.set_spawn(ramp.position, ramp.tangent)
	for i in range(60):
		await physics_frame
	_check(racer.is_on_floor(), "Racer did not settle on existing incline")
	var ramp_start: Vector3 = racer.global_position
	Input.action_press("storm_move_up")
	for i in range(40):
		await physics_frame
	Input.action_release("storm_move_up")
	_check(racer.global_position.z < ramp_start.z - 0.5, "Racer did not advance on incline")
	_check(racer.global_position.y > ramp_start.y, "Racer did not ascend with track")
	_check(racer.is_on_floor(), "Racer lost floor contact on incline")
	scene.queue_free()
	if failed:
		quit(1)
	else:
		print("Racing ground-contact checks passed")
		quit(0)
