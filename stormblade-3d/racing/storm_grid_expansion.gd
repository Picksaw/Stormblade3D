extends Node3D
## Handcrafted optional extension and two deliberate jump shortcuts.
## The original P-shaped course remains intact and is still a traversable route.

const TrackData = preload("res://racing/track_data/track_data.gd")
const TrackBuilder = preload("res://racing/storm_grid_track.gd")
const JumpSpot = preload("res://racing/jump_spot.gd")
const RouteAssembler = preload("res://racing/track_data/route_assembler.gd")

# Open connector from the original upper corner to its eastern corner. The final
# implicit closing segment is excluded: the original course already supplies it.
const EXPANSION_ROUTE := [
	Vector3(85, 8, -100),
	Vector3(145, 8, -100),
	Vector3(175, 12, -130),
	Vector3(175, 12, -310),
	Vector3(215, 18, -350),
	Vector3(400, 18, -350),
	Vector3(440, 18, -310),
	Vector3(440, 10, -90),
	Vector3(400, 4, -50),
	Vector3(150, 4, -50),
	Vector3(125, 6, -65),
	Vector3(110, 8, -75),
]

# A second optional, connected loop extends the playable surface without scaling
# the original. Its final implicit segment is also supplied by the parent route.
const OUTER_ROUTE := [
	Vector3(440, 18, -310),
	Vector3(485, 20, -355),
	Vector3(510, 24, -430),
	Vector3(560, 28, -485),
	Vector3(650, 28, -500),
	Vector3(715, 26, -475),
	Vector3(735, 24, -420),
	Vector3(720, 22, -370),
	Vector3(755, 20, -325),
	Vector3(815, 20, -320),
	Vector3(865, 24, -350),
	Vector3(915, 24, -325),
	Vector3(930, 22, -270),
	Vector3(910, 18, -215),
	Vector3(865, 16, -180),
	Vector3(800, 16, -180),
	Vector3(755, 14, -215),
	Vector3(690, 14, -220),
	Vector3(640, 12, -180),
	Vector3(575, 12, -160),
	Vector3(500, 10, -120),
	Vector3(440, 10, -90),
]

# Single source for geometry, minimap and validation. Decks are open at the gap.
const JUMPS := [
	{
		"name": "Storm Cut",
		"start": Vector3(181.8, 12, -280),
		"approach": Vector3(189, 12, -285),
		"lip": Vector3(198, 14, -294),
		"landing": Vector3(214, 18, -310),
		"finish": Vector3(254, 18, -350),
		"width": 7.0,
		"minimum_speed": 26.0,
		"impulse": 19.0,
	},
	{
		"name": "Crown Cut",
		"start": Vector3(370, 18, -343.1),
		"approach": Vector3(382, 18, -338),
		"lip": Vector3(392, 20, -330),
		"landing": Vector3(405, 18, -320),
		"finish": Vector3(440, 17.35, -292),
		"width": 8.0,
		"minimum_speed": 18.0,
		"impulse": 13.0,
	},
]

@export var outer_seed: int = 7319
var outer_modules: Array[Dictionary] = []


func _ready() -> void:
	_build_extension()
	for jump in JUMPS:
		_build_jump(
			jump.name,
			jump.start,
			jump.approach,
			jump.lip,
			jump.landing,
			jump.finish,
			jump.width,
			jump.minimum_speed,
			jump.impulse
		)


func _build_extension() -> void:
	_build_branch("ExtendedCourse", EXPANSION_ROUTE, "storm_grid_extension")
	var generated: Dictionary = RouteAssembler.assemble(OUTER_ROUTE, [EXPANSION_ROUTE], outer_seed)
	if generated.is_empty():
		push_error("Outer route rejected by module validation; refusing to build it")
		return
	outer_modules = generated.modules
	_build_branch("OuterCourse", Array(generated.points), "storm_grid_outer")
	_add_sign(Vector3(85, 11.5, -100), "EAST LOOP")
	_add_sign(Vector3(440, 21.5, -310), "OUTER LOOP")


func _build_branch(branch_name: String, points: Array, identifier: String) -> void:
	var data = TrackData.new()
	if not data.configure(PackedVector3Array(points), 14.0, {"id": identifier}):
		push_error("Invalid route: " + branch_name)
		return
	var builder = TrackBuilder.new()
	builder.name = branch_name
	builder.show_landmarks = false
	builder.excluded_segments = PackedInt32Array([points.size() - 1])
	if not builder.set_track_data(data):
		push_error("Could not configure: " + branch_name)
		builder.free()
		return
	add_child(builder)


func _add_sign(at: Vector3, title: String) -> void:
	var sign := Label3D.new()
	sign.text = title
	sign.position = at
	sign.modulate = Color("79f2ff")
	sign.font_size = 44
	sign.pixel_size = 0.025
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(sign)


func _build_jump(
	jump_name: String,
	start: Vector3,
	approach: Vector3,
	lip: Vector3,
	landing: Vector3,
	finish: Vector3,
	width: float,
	minimum_speed: float,
	impulse: float
) -> void:
	var section := Node3D.new()
	section.name = jump_name.replace(" ", "")
	add_child(section)
	_build_deck(section, start, approach, width)
	_build_deck(section, approach, lip, width)
	_build_deck(section, landing, finish, width)
	var spot = JumpSpot.new()
	spot.name = "Launch"
	spot.configure(lip, (lip - approach).normalized(), width, minimum_speed, impulse)
	section.add_child(spot)
	var sign := Label3D.new()
	sign.text = jump_name.to_upper() + " / JUMP"
	sign.position = lip + Vector3.UP * 3.5
	sign.modulate = Color("79f2ff")
	sign.font_size = 44
	sign.pixel_size = 0.025
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	section.add_child(sign)


func _build_deck(parent: Node3D, start: Vector3, finish: Vector3, width: float) -> void:
	var direction: Vector3 = (finish - start).normalized()
	var side := Vector3(-direction.z, 0, direction.x).normalized() * width * 0.5
	var a := start - side
	var b := start + side
	var c := finish + side
	var d := finish - side
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("152142")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, material)
	for vertex in [a, b, c, a, c, d]:
		mesh.surface_add_vertex(vertex)
	mesh.surface_end()
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	parent.add_child(visual)
	# Thin cyan deck edges keep optional ramps distinct without bloom.
	var marker_material := StandardMaterial3D.new()
	marker_material.albedo_color = Color("79f2ff")
	marker_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var marker_mesh := ImmediateMesh.new()
	marker_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, marker_material)
	var inset := side.normalized() * 0.12
	var lift := Vector3.UP * 0.04
	for vertex in [
		a + lift,
		a + inset + lift,
		d + inset + lift,
		a + lift,
		d + inset + lift,
		d + lift,
		b - inset + lift,
		b + lift,
		c + lift,
		b - inset + lift,
		c + lift,
		c - inset + lift
	]:
		marker_mesh.surface_add_vertex(vertex)
	marker_mesh.surface_end()
	var markers := MeshInstance3D.new()
	markers.mesh = marker_mesh
	parent.add_child(markers)
	var body := StaticBody3D.new()
	body.name = "JumpDeck"
	body.collision_layer = 1
	body.collision_mask = 1
	# Used only after this exact collision surface has been hit by a grounded racer.
	body.set_meta("safe_segment_start", start)
	body.set_meta("safe_segment_end", finish)
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(PackedVector3Array([a, c, b, a, d, c]))
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	parent.add_child(body)
