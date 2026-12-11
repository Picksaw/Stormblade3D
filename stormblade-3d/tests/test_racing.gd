extends SceneTree

const RacerScript = preload("res://racing/racing_player.gd")
var failed := false


func _initialize() -> void:
	var racer := RacerScript.new()
	_check(racer.activate_boost(), "First boost should activate")
	_check(is_equal_approx(racer.boost_remaining, racer.boost_duration), "Boost duration incorrect")
	_check(not racer.activate_boost(), "Boost should not reactivate during cooldown")
	racer.cooldown_remaining = 0.0
	racer.boost_remaining = 0.0
	racer.set_paused(true)
	_check(not racer.activate_boost(), "Paused racer should not boost")
	racer.set_paused(false)
	_check(racer.activate_boost(), "Boost should reactivate when ready")
	racer.set_spawn(Vector3(3, 4, 5), Vector3.RIGHT)
	_check(racer.position.is_equal_approx(Vector3(3, 4.15, 5)), "Spawn position incorrect")
	_check(is_equal_approx(racer.heading, -PI * 0.5), "Spawn heading incorrect")
	_check(
		is_zero_approx(racer.speed) and is_zero_approx(racer.cooldown_remaining),
		"Reset should clear state"
	)
	racer.free()
	if failed:
		quit(1)
	else:
		print("Racing state checks passed")
		quit(0)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)
