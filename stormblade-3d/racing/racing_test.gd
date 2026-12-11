extends Node3D

@onready var racer = $Racer
@onready var camera = $ChaseCamera
@onready var hud = $CanvasLayer/RacingHUD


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
	var course = $StormGridTrack.get_track_data()
	if course != null:
		var spawn: Dictionary = course.sample(6.0)
		racer.set_spawn(spawn.position, spawn.tangent)
	var recovery_routes: Array[Node] = [$StormGridTrack, $StormGridExpansion/ExtendedCourse]
	var outer: Node = $StormGridExpansion.get_node_or_null("OuterCourse")
	if outer != null:
		recovery_routes.append(outer)
	racer.configure_recovery(recovery_routes)
	camera.configure(racer)
	hud.racer = racer
	hud.configure_minimap($StormGridTrack, $StormGridExpansion)
	hud.steering_changed.connect(racer.set_touch_input)
	hud.boost_requested.connect(racer.activate_boost)
	hud.pause_requested.connect(_toggle_pause)
	hud.camera_requested.connect(camera.toggle_view)
	hud.reset_requested.connect(_reset)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_P:
				_toggle_pause()
			KEY_C:
				camera.toggle_view()
			KEY_R:
				_reset()


func _toggle_pause() -> void:
	racer.set_paused(not racer.paused)


func _reset() -> void:
	racer.recover_to_safe()
	camera.configure(racer)
