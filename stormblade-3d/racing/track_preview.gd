extends Node3D
## Stage-one course review only; this is not a race.

var overview := true
var camera: Camera3D
var label: Label


func _ready() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("05060f")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("739ac2")
	environment.ambient_light_energy = 0.30
	world.environment = environment
	add_child(world)
	camera = Camera3D.new()
	camera.current = true
	camera.far = 600.0
	add_child(camera)
	_set_view()
	var layer := CanvasLayer.new()
	add_child(layer)
	label = Label.new()
	label.position = Vector2(24, 20)
	label.add_theme_color_override("font_color", Color("c9fbff"))
	label.add_theme_font_size_override("font_size", 18)
	label.text = "STORM GRID / COURSE REVIEW\nC: CHANGE CAMERA  ·  NO RACING SYSTEM YET"
	layer.add_child(label)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
		overview = not overview
		_set_view()


func _set_view() -> void:
	if overview:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 190.0
		camera.position = Vector3(55, 150, -32.5)
		camera.look_at(Vector3(55, 0, -32.5), Vector3.FORWARD)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 52.0
		camera.position = Vector3(145, 105, 85)
		camera.look_at(Vector3(55, 2, -35), Vector3.UP)
