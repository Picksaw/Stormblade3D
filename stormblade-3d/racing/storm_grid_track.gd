extends Node3D
## Hand-authored closed course. Coordinates are provisional world units.
## The same points and cumulative distances are intended for all future race systems.

# Consecutive points form connected slopes. The last point joins the first.
const ROUTE := [
	Vector3(0, 0, 35),
	Vector3(0, 0, -30),
	Vector3(0, 4, -75),
	Vector3(25, 8, -100),
	Vector3(85, 8, -100),
	Vector3(110, 8, -75),
	Vector3(110, 3, -20),
	Vector3(85, 0, 5),
	Vector3(35, 0, 5),
	Vector3(35, 0, 35),
]

@export_range(6.0, 30.0, 0.5) var track_width := 14.0
@export var show_landmarks := true

var cumulative_distances: PackedFloat32Array = []
var total_length := 0.0


func _ready() -> void:
	_rebuild_distances()
	_build_surface()
	if show_landmarks:
		_build_landmarks()


func _rebuild_distances() -> void:
	cumulative_distances.clear()
	total_length = 0.0
	for i in range(ROUTE.size()):
		cumulative_distances.append(total_length)
		total_length += ROUTE[i].distance_to(ROUTE[(i + 1) % ROUTE.size()])


func sample_course(distance: float) -> Dictionary:
	# Distance is measured in 3D along the closed centerline.
	if cumulative_distances.size() != ROUTE.size():
		_rebuild_distances()
	var wrapped := fposmod(distance, total_length)
	for i in range(ROUTE.size()):
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[(i + 1) % ROUTE.size()]
		var length := a.distance_to(b)
		if wrapped <= cumulative_distances[i] + length or i == ROUTE.size() - 1:
			var t := clampf((wrapped - cumulative_distances[i]) / length, 0.0, 1.0)
			return {"position": a.lerp(b, t), "direction": (b - a).normalized(), "segment": i}
	return {}


func _corner_offset(index: int) -> Vector3:
	var previous: Vector3 = ROUTE[posmod(index - 1, ROUTE.size())]
	var current: Vector3 = ROUTE[index]
	var following: Vector3 = ROUTE[(index + 1) % ROUTE.size()]
	var incoming := Vector3(current.x - previous.x, 0, current.z - previous.z).normalized()
	var outgoing := Vector3(following.x - current.x, 0, following.z - current.z).normalized()
	var normal_a := Vector3(-incoming.z, 0, incoming.x)
	var normal_b := Vector3(-outgoing.z, 0, outgoing.x)
	var miter := (normal_a + normal_b).normalized()
	var denominator := maxf(miter.dot(normal_a), 0.25)
	return miter * (track_width * 0.5 / denominator)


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


func _build_surface() -> void:
	var floor_mesh := ImmediateMesh.new()
	var line_mesh := ImmediateMesh.new()
	var collision_faces := PackedVector3Array()
	floor_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(Color("101936")))
	line_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(Color(0.38, 0.69, 1.0, 0.32)))
	for i in range(ROUTE.size()):
		var next := (i + 1) % ROUTE.size()
		var a: Vector3 = ROUTE[i]
		var b: Vector3 = ROUTE[next]
		var offset_a := _corner_offset(i)
		var offset_b := _corner_offset(next)
		var left_a := a - offset_a
		var right_a := a + offset_a
		var left_b := b - offset_b
		var right_b := b + offset_b
		_quad(floor_mesh, left_a, right_a, right_b, left_b)
		collision_faces.append_array(
			PackedVector3Array([left_a, right_a, right_b, left_a, right_b, left_b])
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
