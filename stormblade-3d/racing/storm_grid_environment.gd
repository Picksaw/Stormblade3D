extends Node3D
## Optional presentation layer. It never changes the track, collisions or course data.

const STRUCTURE := Color("111c39")
const CYAN := Color("4ec0d5")
const VIOLET := Color("8c70c6")
const PALE := Color("b1e8ee")

@export var show_particles := true
@export var show_labels := true

var track_data
var structure_beams: Array = []
var cyan_beams: Array = []
var violet_beams: Array = []
var pale_beams: Array = []


func _ready() -> void:
	var track = get_node("../StormGridTrack")
	track_data = track.get_track_data()
	if track_data == null:
		push_error("Storm Grid environment requires valid track data")
		return
	_build_course_details()
	_build_gate(0, "01 / THRESHOLD", CYAN)
	_build_gate(2, "02 / ASCENT", VIOLET)
	_build_gate(4, "03 / CROWN", PALE)
	_build_gate(6, "04 / DESCENT", CYAN)
	_build_architecture()
	_add_batch("Architecture", structure_beams, STRUCTURE)
	_add_batch("CyanDetails", cyan_beams, CYAN)
	_add_batch("VioletDetails", violet_beams, VIOLET)
	_add_batch("PaleDetails", pale_beams, PALE)
	if show_particles:
		_add_motes()
	# Expansion is a later sibling, so wait until all scene children are ready.
	_build_outer_architecture.call_deferred()


func _beam(list: Array, a: Vector3, b: Vector3, width: float) -> void:
	list.append([a, b, width])


func _course_point(segment: int, t: float) -> Vector3:
	var a: Vector3 = track_data.get_point(segment)
	var b: Vector3 = track_data.get_point((segment + 1) % track_data.get_point_count())
	return a.lerp(b, t)


func _direction(segment: int) -> Vector3:
	var a: Vector3 = track_data.get_point(segment)
	var b: Vector3 = track_data.get_point((segment + 1) % track_data.get_point_count())
	return (b - a).normalized()


func _side(direction: Vector3) -> Vector3:
	return Vector3(-direction.z, 0.0, direction.x).normalized()


func _build_course_details() -> void:
	var count: int = track_data.get_point_count()
	for i in range(count):
		var next := (i + 1) % count
		var a: Vector3 = track_data.get_point(i)
		var b: Vector3 = track_data.get_point(next)
		# Reuse the surface's corner offsets so edge strips follow its exact outline.
		var offset_a: Vector3 = track_data.get_corner_offset(i)
		var offset_b: Vector3 = track_data.get_corner_offset(next)
		var lift := Vector3(0, 0.07, 0)
		for sign_side in [-1.0, 1.0]:
			var edge_a: Vector3 = a + offset_a * sign_side + lift
			var edge_b: Vector3 = b + offset_b * sign_side + lift
			_beam(cyan_beams, edge_a, edge_b, 0.10)
		var direction := _direction(i)
		var side := _side(direction)
		var segment_length := a.distance_to(b)
		# Small directional chevrons are placed away from corners, in the surface plane.
		var steps := maxi(1, int(segment_length / 20.0))
		for j in range(steps):
			var t := (float(j) + 0.5) / float(steps)
			var center := _course_point(i, t) + lift
			_beam(pale_beams, center - direction * 1.2 - side * 1.0, center, 0.08)
			_beam(pale_beams, center - direction * 1.2 + side * 1.0, center, 0.08)
		if absf(b.y - a.y) > 0.5:
			# Repeated short violet edge ticks describe grade without changing the ramp.
			for j in range(1, 8):
				var t := float(j) / 8.0
				var middle := _course_point(i, t) + lift
				for sign_side in [-1.0, 1.0]:
					var outer: Vector3 = middle + side * (track_data.get_width() * 0.44 * sign_side)
					var inner: Vector3 = middle + side * (track_data.get_width() * 0.36 * sign_side)
					_beam(violet_beams, inner, outer, 0.12)


func _build_gate(segment: int, title: String, color: Color) -> void:
	# Gate structures are visual landmarks only: no areas, collision, or race state.
	var center := _course_point(segment, 0.5)
	var direction := _direction(segment)
	var side := _side(direction)
	var half_width: float = track_data.get_width() * 0.5 + 2.2
	var gate_height := 8.0
	var left := center - side * half_width
	var right := center + side * half_width
	var up := Vector3.UP * gate_height
	_beam(structure_beams, left, left + up, 0.80)
	_beam(structure_beams, right, right + up, 0.80)
	_beam(structure_beams, left + up, right + up, 0.70)
	var accent: Array = violet_beams if color == VIOLET else cyan_beams
	if color == PALE:
		accent = pale_beams
	_beam(accent, left + side * 0.46, left + up + side * 0.46, 0.10)
	_beam(accent, right - side * 0.46, right + up - side * 0.46, 0.10)
	_beam(accent, left + up + Vector3.UP * 0.42, right + up + Vector3.UP * 0.42, 0.10)
	if show_labels:
		var label := Label3D.new()
		label.name = "SectionLabel"
		label.text = title
		label.font_size = 40
		label.pixel_size = 0.015
		label.modulate = color
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.position = center + up + Vector3.UP * 1.2
		add_child(label)
	_add_light(center + up * 0.65, color)


func _build_architecture() -> void:
	# Large, sparse frames sit outside the route instead of becoming a city skyline.
	_monolith(Vector3(-26, -4, -65), 27.0, CYAN)
	_monolith(Vector3(135, -3, -72), 32.0, VIOLET)
	_monolith(Vector3(66, 1, -130), 24.0, PALE)
	_monolith(Vector3(127, -5, 5), 21.0, CYAN)
	# A suspended diamond over the void north of the elevated section.
	var center := Vector3(57, 29, -124)
	var top := center + Vector3(0, 12, 0)
	var bottom := center - Vector3(0, 12, 0)
	var left := center - Vector3(14, 0, 0)
	var right := center + Vector3(14, 0, 0)
	for edge in [[top, left], [left, bottom], [bottom, right], [right, top]]:
		_beam(structure_beams, edge[0], edge[1], 0.85)
		_beam(violet_beams, edge[0] + Vector3(0, 0, 0.48), edge[1] + Vector3(0, 0, 0.48), 0.10)


func _build_outer_architecture() -> void:
	var outer: Node = get_node_or_null("../StormGridExpansion/OuterCourse")
	if outer == null:
		return
	var data = outer.call("get_track_data")
	var silhouettes: Array = []
	var accents: Array = []
	# Four deliberately placed assemblies frame turns and straights. They are
	# visual-only, batched and set well outside the road's collision corridor.
	for item in [[3, 70.0, 1.0], [8, 56.0, -1.0], [13, 85.0, 1.0], [18, 62.0, -1.0]]:
		var segment: Dictionary = data.get_segment(item[0])
		var start: Vector3 = segment.start
		var finish: Vector3 = segment.end
		var center: Vector3 = start.lerp(finish, 0.5)
		var side: Vector3 = _side(finish - start)
		var height: float = item[1]
		var sign_side: float = item[2]
		var base: Vector3 = center + side * 36.0 * sign_side + Vector3.DOWN * 16.0
		var top: Vector3 = base + Vector3.UP * height
		var cross: Vector3 = side * 9.0
		# Layered pylons, cantilever and a recessed light seam instead of a
		# repeating single neon column. No lights or collision bodies are added.
		_beam(silhouettes, base - cross, top - cross * 0.5, 4.0)
		_beam(silhouettes, base + cross, top + cross * 0.5, 4.0)
		_beam(silhouettes, top - cross * 0.6, top + cross * 0.6, 3.0)
		_beam(
			silhouettes,
			base + Vector3.UP * height * 0.42 - cross,
			base + Vector3.UP * height * 0.72 + cross * 0.5,
			2.0
		)
		_beam(silhouettes, top, top - side * sign_side * 18.0, 2.5)
		_beam(accents, base + Vector3.UP * 10.0 - cross, top - cross * 0.5, 0.16)
		_beam(accents, top - side * sign_side * 18.0, top - side * sign_side * 9.0, 0.14)
	_add_batch("OuterMegastructures", silhouettes, STRUCTURE)
	_add_batch("OuterArchitecturalAccents", accents, CYAN)


func _monolith(base: Vector3, height: float, color: Color) -> void:
	var top := base + Vector3.UP * height
	_beam(structure_beams, base, top, 3.0)
	var accent: Array = violet_beams if color == VIOLET else cyan_beams
	if color == PALE:
		accent = pale_beams
	_beam(accent, base + Vector3(1.55, 3, 0), top + Vector3(1.55, -2, 0), 0.14)
	_beam(accent, top + Vector3(-2.1, -1, 0), top + Vector3(2.1, -1, 0), 0.16)


func _add_batch(batch_name: String, beams: Array, color: Color) -> void:
	if beams.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = (
		BaseMaterial3D.SHADING_MODE_PER_PIXEL
		if batch_name == "Architecture" or batch_name == "OuterMegastructures"
		else BaseMaterial3D.SHADING_MODE_UNSHADED
	)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for beam in beams:
		_box_beam(mesh, beam[0], beam[1], beam[2])
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.name = batch_name
	instance.mesh = mesh
	add_child(instance)


func _box_beam(mesh: ImmediateMesh, a: Vector3, b: Vector3, width: float) -> void:
	var direction := (b - a).normalized()
	var reference := Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	var u := direction.cross(reference).normalized() * width * 0.5
	var v := direction.cross(u).normalized() * width * 0.5
	var corners := [
		a - u - v, a + u - v, a + u + v, a - u + v, b - u - v, b + u - v, b + u + v, b - u + v
	]
	var indices := [
		0,
		2,
		1,
		0,
		3,
		2,
		4,
		5,
		6,
		4,
		6,
		7,
		0,
		1,
		5,
		0,
		5,
		4,
		1,
		2,
		6,
		1,
		6,
		5,
		2,
		3,
		7,
		2,
		7,
		6,
		3,
		0,
		4,
		3,
		4,
		7
	]
	for i in range(0, indices.size(), 3):
		var p: Vector3 = corners[indices[i]]
		var q: Vector3 = corners[indices[i + 1]]
		var r: Vector3 = corners[indices[i + 2]]
		var normal := (q - p).cross(r - p).normalized()
		for vertex in [p, q, r]:
			mesh.surface_set_normal(normal)
			mesh.surface_add_vertex(vertex)


func _add_light(at: Vector3, color: Color) -> void:
	# Unshadowed, limited-range lights; emissive-looking strips do not require bloom.
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = 0.35
	light.omni_range = 10.0
	light.shadow_enabled = false
	add_child(light)


func _add_motes() -> void:
	var motes := CPUParticles3D.new()
	motes.name = "AmbientMotes"
	motes.position = Vector3(55, 7, -32)
	motes.amount = 48
	motes.lifetime = 12.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(82, 12, 90)
	motes.direction = Vector3.UP
	motes.spread = 45.0
	motes.initial_velocity_min = 0.04
	motes.initial_velocity_max = 0.15
	motes.gravity = Vector3.ZERO
	motes.scale_amount_min = 0.05
	motes.scale_amount_max = 0.13
	var mote_mesh := SphereMesh.new()
	mote_mesh.radius = 0.5
	mote_mesh.height = 1.0
	mote_mesh.radial_segments = 4
	mote_mesh.rings = 2
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.35, 0.72, 0.85, 0.35)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mesh.material = material
	motes.mesh = mote_mesh
	add_child(motes)
