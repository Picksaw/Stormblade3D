extends Node3D
## Hand-authored closed course. Coordinates are provisional world units.
## The same points and cumulative distances are intended for all future race systems.

const StormGridTemplate = preload("res://racing/track_data/storm_grid_template.gd")

@export_range(6.0, 30.0, 0.5) var track_width := 14.0
@export var show_landmarks := true
# Optional modular connector: skip specific centerline segments when constructing surfaces.
@export var excluded_segments := PackedInt32Array()

var track_data
var cumulative_distances := PackedFloat32Array()
var total_length := 0.0


func _ready() -> void:
	if get_track_data() == null:
		return
	_build_surface()
	if show_landmarks:
		_build_landmarks()


func set_track_data(data) -> bool:
	# Inject a validated alternative before adding this builder to the scene tree.
	# Replacing data after construction would leave geometry and collision out of sync.
	if is_inside_tree() or data == null or not data.is_valid():
		return false
	track_data = data
	track_width = data.get_width()
	_sync_distance_cache()
	return true


func _sync_distance_cache() -> void:
	cumulative_distances = track_data.get_cumulative_distances()
	total_length = track_data.get_total_length()


func get_track_data():
	if track_data == null:
		track_data = StormGridTemplate.create(track_width)
		if track_data != null:
			_sync_distance_cache()
	return track_data


func sample_course(distance: float) -> Dictionary:
	var data = get_track_data()
	return data.sample(distance) if data != null else {}


func _material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	result.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		result.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return result


func _triangle(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3) -> void:
	mesh.surface_add_vertex(a)
	mesh.surface_add_vertex(b)
	mesh.surface_add_vertex(c)


func _quad(mesh: ImmediateMesh, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_triangle(mesh, a, b, c)
	_triangle(mesh, a, c, d)


func get_surface_offset(index: int) -> Vector3:
	var data = get_track_data()
	var count: int = data.get_point_count()
	var previous: int = posmod(index - 1, count)
	# Excluded closing edges are not real neighbors: terminate open connectors
	# perpendicular to their actual incoming/outgoing road instead of mitring
	# against an imaginary, potentially hundreds-of-units-long closing edge.
	if excluded_segments.has(previous) and not excluded_segments.has(index):
		var outgoing: Dictionary = data.get_segment(index)
		return outgoing.lateral * data.get_width() * 0.5
	if excluded_segments.has(index) and not excluded_segments.has(previous):
		var incoming: Dictionary = data.get_segment(previous)
		return incoming.lateral * data.get_width() * 0.5
	return data.get_corner_offset(index)


func _build_surface() -> void:
	var floor_mesh := ImmediateMesh.new()
	var line_mesh := ImmediateMesh.new()
	var collision_faces := PackedVector3Array()
	floor_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(Color("101936")))
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(Color(0.38, 0.69, 1.0, 0.32)))
	var data = get_track_data()
	for i in range(data.get_point_count()):
		if excluded_segments.has(i):
			continue
		var next: int = (i + 1) % data.get_point_count()
		var a: Vector3 = data.get_point(i)
		var b: Vector3 = data.get_point(next)
		var offset_a: Vector3 = get_surface_offset(i)
		var offset_b: Vector3 = get_surface_offset(next)
		var left_a := a - offset_a
		var right_a := a + offset_a
		var left_b := b - offset_b
		var right_b := b + offset_b
		_quad(floor_mesh, left_a, right_a, right_b, left_b)
		# Godot's clockwise face normal must point up for one-sided floor collision.
		# The visual mesh remains unchanged; only the collision winding is reversed.
		collision_faces.append_array(
			PackedVector3Array([left_a, right_b, right_a, left_a, left_b, right_b])
		)
		# Subtle seams and cross-grid, all batched in one mesh.
		var lift := Vector3(0, 0.025, 0)
		var line_width := 0.035
		for fraction in [0.0, 0.25, 0.5, 0.75, 1.0]:
			var p := left_a.lerp(right_a, fraction)
			var q := left_b.lerp(right_b, fraction)
			var side := Vector3(-(q - p).z, 0, (q - p).x).normalized() * line_width
			_quad(line_mesh, p - side + lift, p + side + lift, q + side + lift, q - side + lift)
		var divisions := maxi(1, int(a.distance_to(b) / 7.0))
		for step in range(divisions + 1):
			var t := float(step) / float(divisions)
			var left := left_a.lerp(left_b, t) + lift
			var right := right_a.lerp(right_b, t) + lift
			var along := Vector3(b.x - a.x, 0, b.z - a.z).normalized() * line_width
			_quad(line_mesh, left - along, right - along, right + along, left + along)
	floor_mesh.surface_end()
	line_mesh.surface_end()
	var floor_instance := MeshInstance3D.new()
	floor_instance.name = "CourseSurface"
	floor_instance.mesh = floor_mesh
	add_child(floor_instance)
	var lines := MeshInstance3D.new()
	lines.name = "CourseGrid"
	lines.mesh = line_mesh
	add_child(lines)
	var body := StaticBody3D.new()
	body.name = "CourseCollision"
	body.collision_layer = 1
	body.collision_mask = 1
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(collision_faces)
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	add_child(body)


func _landmark(at: Vector3, color: Color, height: float) -> void:
	var tower := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.4, height, 1.4)
	tower.mesh = mesh
	tower.position = at + Vector3(0, height * 0.5, 0)
	tower.material_override = _material(Color("111a37"))
	add_child(tower)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(1.48, 0.14, 1.48)
	stripe.mesh = stripe_mesh
	stripe.position = at + Vector3(0, height - 0.4, 0)
	stripe.material_override = _material(color)
	add_child(stripe)


func _build_landmarks() -> void:
	_landmark(Vector3(-11, 0, 27), Color("79f2ff"), 7.0)
	_landmark(Vector3(11, 0, 27), Color("79f2ff"), 7.0)
	_landmark(Vector3(-12, 4, -75), Color("a97bff"), 11.0)
	_landmark(Vector3(85, 8, -112), Color("ffd166"), 9.0)
	_landmark(Vector3(122, 8, -75), Color("ff4d6d"), 12.0)
	_landmark(Vector3(47, 0, 17), Color("79f2ff"), 6.0)
