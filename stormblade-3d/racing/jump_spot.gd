extends Area3D
## Launch only from an authored ramp, with forward motion and ground contact.

var launch_direction := Vector3.FORWARD
var minimum_speed := 0.0
var upward_impulse := 0.0
var jump_width := 6.0
var launched: Dictionary = {}


func configure(
	lip: Vector3, direction: Vector3, width: float, minimum: float, impulse: float
) -> void:
	launch_direction = Vector3(direction.x, 0, direction.z).normalized()
	minimum_speed = minimum
	upward_impulse = impulse
	jump_width = width
	position = lip - launch_direction * 0.25 + Vector3.UP * 1.0
	rotation.y = atan2(-launch_direction.x, -launch_direction.z)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var box := BoxShape3D.new()
	box.size = Vector3(jump_width, 2.4, 0.4)
	var collision := CollisionShape3D.new()
	collision.shape = box
	add_child(collision)
	body_exited.connect(_on_body_exited)


func _physics_process(_delta: float) -> void:
	# A racer can enter below the threshold and accelerate while in the zone.
	# Retry while overlapping, but launch at most once per crossing.
	for body in get_overlapping_bodies():
		if body is CharacterBody3D and body.has_method("launch_from_jump"):
			var id: int = body.get_instance_id()
			if (
				not launched.has(id)
				and body.call("launch_from_jump", launch_direction, minimum_speed, upward_impulse)
			):
				launched[id] = true


func _on_body_exited(body: Node3D) -> void:
	launched.erase(body.get_instance_id())
