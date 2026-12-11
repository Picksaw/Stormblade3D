extends Node3D

# Visual-only prototype. All dimensions are provisional, not original world units.
const CYAN := Color("79f2ff")
const EYES := Color("c9fbff")
const BODY := Color("0f1838")
const HOOD := Color("1b2a5e")
const CAPE := Color("16224d")
const BLADE := Color("dff9ff")
const GOLD := Color("ffd166")
const BOUNDS := Vector2(11.0, 13.0)
const SPEED := 4.0

var hero: Node3D
var cape_left: Node3D
var cape_right: Node3D
var leg_left: Node3D
var leg_right: Node3D
var camera: Camera3D
var hud: Control
var direction := Vector2.ZERO
var velocity := Vector2.ZERO
var camera_perspective := false
var paused := false
var motion_time := 0.0


func _ready() -> void:
	_build_world()
	_build_hero()
	_build_camera()
	_build_hud()


func _physics_process(delta: float) -> void:
	if paused:
		return
	var keyboard := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var input_dir: Vector2 = direction if direction.length() > 0.05 else keyboard
	velocity = velocity.move_toward(input_dir * SPEED, 22.0 * delta)
	var next := hero.position + Vector3(velocity.x, 0.0, velocity.y) * delta
	hero.position = Vector3(
		clampf(next.x, -BOUNDS.x, BOUNDS.x), 0.0, clampf(next.z, -BOUNDS.y, BOUNDS.y)
	)
	if input_dir.length() > 0.05:
		var target := atan2(-input_dir.x, -input_dir.y)
		hero.rotation.y = lerp_angle(hero.rotation.y, target, minf(1.0, delta * 14.0))
	motion_time += delta * (3.5 + velocity.length() * 2.0)
	var amount := clampf(velocity.length() / SPEED, 0.0, 1.0)
	leg_left.rotation.x = sin(motion_time) * 0.28 * amount
	leg_right.rotation.x = -sin(motion_time) * 0.28 * amount
	cape_left.rotation.y = sin(motion_time * 0.55) * 0.035 * amount
	cape_right.rotation.y = -sin(motion_time * 0.55) * 0.035 * amount


func _process(delta: float) -> void:
	if camera == null or hero == null:
		return
	var offset := Vector3(0, 18, 0.001) if not camera_perspective else Vector3(0, 14, 8.5)
	var target_pos := hero.position + offset
	camera.position = camera.position.lerp(target_pos, minf(1.0, delta * 6.0))
	camera.look_at(
		camera.position - offset, Vector3.FORWARD if not camera_perspective else Vector3.UP
	)


func set_camera_mode(perspective: bool) -> void:
	camera_perspective = perspective
	camera.projection = (
		Camera3D.PROJECTION_PERSPECTIVE if perspective else Camera3D.PROJECTION_ORTHOGONAL
	)
	camera.fov = 52.0
	camera.size = 16.0
	camera.position = (
		hero.position + (Vector3(0, 14, 8.5) if perspective else Vector3(0, 18, 0.001))
	)


func set_move(value: Vector2) -> void:
	direction = value.limit_length(1.0)


func set_paused(value: bool) -> void:
	paused = value
	if value:
		direction = Vector2.ZERO
		velocity = Vector2.ZERO


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		direction = Vector2.ZERO
		velocity = Vector2.ZERO


func _material(color: Color, transparent := false) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = false
	return mat


func _line(parent: Node3D, points: PackedVector3Array, color: Color, width: float = 0.025) -> void:
	# Thin mesh strips rather than full-screen bloom keep the cores crisp.
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(color, color.a < 1.0))
	for i in range(points.size() - 1):
		var a := points[i]
		var b := points[i + 1]
		var side := Vector3(-(b - a).z, 0, (b - a).x).normalized() * width * 0.5
		for v in [a - side, a + side, b + side, a - side, b + side, b - side]:
			mesh.surface_add_vertex(v)
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)


func _shape(parent: Node3D, points: Array[Vector3], color: Color, depth: float = 0.08) -> Node3D:
	# Faceted top and side surfaces with varying height make real 3D volumes.
	var node := Node3D.new()
	parent.add_child(node)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _material(color))
	for i in range(1, points.size() - 1):
		for p in [points[0], points[i], points[i + 1]]:
			mesh.surface_add_vertex(p)
	for i in range(points.size()):
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		var down := Vector3(0, depth, 0)
		for p in [a, b, b - down, a, b - down, a - down]:
			mesh.surface_add_vertex(p)
	mesh.surface_end()
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	node.add_child(instance)
	return node


func _outline(parent: Node3D, points: Array[Vector3], color := CYAN, width := 0.025) -> void:
	var path := PackedVector3Array(points)
	path.append(points[0])
	_line(parent, path, color, width)


func _build_world() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("05060f")
	environment.environment = env
	add_child(environment)

	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(26, 32)
	var floor_instance := MeshInstance3D.new()
	floor_instance.mesh = floor_mesh
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
  float d = clamp(length((UV - vec2(0.5)) * vec2(0.85, 1.0)) * 1.6, 0.0, 1.0);
  vec3 center = vec3(0.078, 0.110, 0.247);
  vec3 mid = vec3(0.047, 0.067, 0.188);
  vec3 edge = vec3(0.024, 0.031, 0.102);
  ALBEDO = d < 0.55 ? mix(center, mid, d / 0.55) : mix(mid, edge, (d - 0.55) / 0.45);
}
"""
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = shader
	floor_instance.material_override = floor_mat
	add_child(floor_instance)

	var grid_color := Color(0.37, 0.52, 1.0, 0.10)
	for x in range(-12, 13):
		_line(
			self,
			PackedVector3Array([Vector3(x, 0.012, -15), Vector3(x, 0.012, 15)]),
			grid_color,
			0.012
		)
	for z in range(-15, 16):
		_line(
			self,
			PackedVector3Array([Vector3(-12, 0.012, z), Vector3(12, 0.012, z)]),
			grid_color,
			0.012
		)
	for radius in [2.5, 5.0, 7.5]:
		var ring := PackedVector3Array()
		for i in range(97):
			var angle := TAU * i / 96.0
			ring.append(Vector3(cos(angle) * radius, 0.02, sin(angle) * radius))
		_line(self, ring, Color(0.51, 0.71, 1.0, 0.13), 0.025)
	_line(
		self,
		PackedVector3Array(
			[
				Vector3(-12.5, 0.03, -15.5),
				Vector3(12.5, 0.03, -15.5),
				Vector3(12.5, 0.03, 15.5),
				Vector3(-12.5, 0.03, 15.5),
				Vector3(-12.5, 0.03, -15.5)
			]
		),
		Color(0.47, 0.95, 1.0, 0.55),
		0.045
	)
	_line(
		self,
		PackedVector3Array(
			[
				Vector3(-12.2, 0.025, -15.2),
				Vector3(12.2, 0.025, -15.2),
				Vector3(12.2, 0.025, 15.2),
				Vector3(-12.2, 0.025, 15.2),
				Vector3(-12.2, 0.025, -15.2)
			]
		),
		Color(0.66, 0.48, 1.0, 0.20),
		0.10
	)
	for crack in [
		PackedVector3Array(
			[
				Vector3(-9, 0.02, 3),
				Vector3(-7, 0.02, 4),
				Vector3(-7.5, 0.02, 5),
				Vector3(-5, 0.02, 6)
			]
		),
		PackedVector3Array(
			[Vector3(4, 0.02, -5), Vector3(5, 0.02, -3), Vector3(7, 0.02, -4), Vector3(8, 0.02, -2)]
		)
	]:
		_line(self, crack, Color(0.47, 0.78, 1.0, 0.12), 0.025)


func _build_hero() -> void:
	hero = Node3D.new()
	hero.name = "Stormborn"
	add_child(hero)
	# In this coordinate system the pointed hood faces toward negative Z.
	var shadow := MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.72
	shadow_mesh.bottom_radius = 0.72
	shadow_mesh.height = 0.01
	shadow.mesh = shadow_mesh
	shadow.scale = Vector3(1, 1, 0.7)
	shadow.position.y = 0.025
	shadow.material_override = _material(Color(0.008, 0.012, 0.047, 0.55), true)
	hero.add_child(shadow)
	# Cape and legs remain separate for controlled motion.
	var left_cape: Array[Vector3] = [
		Vector3(-0.48, 0.16, 0.0),
		Vector3(-0.12, 0.20, 0.18),
		Vector3(-0.16, 0.12, 1.16),
		Vector3(-0.8, 0.10, 0.85)
	]
	var right_cape: Array[Vector3] = [
		Vector3(0.12, 0.20, 0.18),
		Vector3(0.48, 0.16, 0.0),
		Vector3(0.8, 0.10, 0.85),
		Vector3(0.16, 0.12, 1.16)
	]
	cape_left = _shape(hero, left_cape, CAPE, 0.07)
	cape_right = _shape(hero, right_cape, CAPE, 0.07)
	leg_left = _shape(
		hero,
		[
			Vector3(-0.3, 0.17, 0.34),
			Vector3(-0.12, 0.17, 0.34),
			Vector3(-0.12, 0.14, 0.72),
			Vector3(-0.3, 0.14, 0.72)
		],
		BODY
	)
	leg_right = _shape(
		hero,
		[
			Vector3(0.12, 0.17, 0.34),
			Vector3(0.3, 0.17, 0.34),
			Vector3(0.3, 0.14, 0.72),
			Vector3(0.12, 0.14, 0.72)
		],
		BODY
	)
	var body: Array[Vector3] = [
		Vector3(0, 0.40, -0.82),
		Vector3(0.60, 0.30, -0.34),
		Vector3(0.39, 0.27, 0.50),
		Vector3(0, 0.34, 0.57),
		Vector3(-0.39, 0.27, 0.50),
		Vector3(-0.60, 0.30, -0.34)
	]
	_shape(hero, body, BODY, 0.16)
	_outline(hero, body, CYAN, 0.025)
	var hood: Array[Vector3] = [
		Vector3(0, 0.55, -1.0),
		Vector3(0.43, 0.38, -0.33),
		Vector3(0.33, 0.38, -0.20),
		Vector3(-0.33, 0.38, -0.20),
		Vector3(-0.43, 0.38, -0.33)
	]
	_shape(hero, hood, HOOD, 0.12)
	_outline(hero, hood, CYAN, 0.025)
	_line(
		hero,
		PackedVector3Array([Vector3(-0.27, 0.44, -0.44), Vector3(-0.09, 0.46, -0.44)]),
		EYES,
		0.055
	)
	_line(
		hero,
		PackedVector3Array([Vector3(0.09, 0.46, -0.44), Vector3(0.27, 0.44, -0.44)]),
		EYES,
		0.055
	)
	_line(
		hero,
		PackedVector3Array(
			[
				Vector3(0.06, 0.43, -0.17),
				Vector3(-0.08, 0.43, 0.04),
				Vector3(0.06, 0.42, 0.04),
				Vector3(-0.06, 0.40, 0.29)
			]
		),
		CYAN,
		0.035
	)
	_build_blade(hero)


func _build_blade(parent: Node3D) -> void:
	var weapon := Node3D.new()
	weapon.position = Vector3(0.70, 0.22, -0.20)
	weapon.rotation.y = -0.55
	parent.add_child(weapon)
	var blade_points: Array[Vector3] = [
		Vector3(-0.13, 0.12, 0),
		Vector3(0.13, 0.12, 0),
		Vector3(0.11, 0.16, -0.95),
		Vector3(0, 0.19, -1.22),
		Vector3(-0.11, 0.16, -0.95)
	]
	_shape(weapon, blade_points, BLADE, 0.08)
	_outline(weapon, blade_points, CYAN, 0.022)
	_line(
		weapon,
		PackedVector3Array([Vector3(0, 0.20, -0.12), Vector3(0, 0.21, -1.05)]),
		Color("57e6ff"),
		0.035
	)
	_line(
		weapon,
		PackedVector3Array([Vector3(-0.25, 0.17, 0.05), Vector3(0.25, 0.17, 0.05)]),
		Color("2a3f7a"),
		0.09
	)
	_line(
		weapon,
		PackedVector3Array([Vector3(0, 0.17, 0.07), Vector3(0, 0.17, 0.32)]),
		Color("101a3a"),
		0.09
	)
	_line(
		weapon,
		PackedVector3Array([Vector3(-0.05, 0.18, 0.32), Vector3(0.05, 0.18, 0.32)]),
		GOLD,
		0.055
	)


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.current = true
	camera.near = 0.1
	camera.far = 100.0
	add_child(camera)
	set_camera_mode(false)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var hud_script := load("res://scripts/prototype_hud.gd")
	hud = Control.new()
	hud.set_script(hud_script)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	hud.connect("move_changed", set_move)
	hud.connect("camera_changed", set_camera_mode)
	hud.connect("pause_changed", set_paused)
