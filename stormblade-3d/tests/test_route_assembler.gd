extends SceneTree

const Assembler = preload("res://racing/track_data/route_assembler.gd")
const Expansion = preload("res://racing/storm_grid_expansion.gd")
var failed := false


func _check(condition: bool, message: String) -> void:
	if not condition:
		failed = true
		push_error(message)


func _initialize() -> void:
	var first: Dictionary = Assembler.assemble(
		Expansion.OUTER_ROUTE, [Expansion.EXPANSION_ROUTE], 7319
	)
	var second: Dictionary = Assembler.assemble(
		Expansion.OUTER_ROUTE, [Expansion.EXPANSION_ROUTE], 7319
	)
	_check(not first.is_empty(), "Valid outer route rejected")
	if not first.is_empty() and not second.is_empty():
		_check(first.points == second.points, "Same seed must reproduce the same layout")
		_check(first.points[0] == Expansion.OUTER_ROUTE[0], "Entry was moved")
		_check(first.points[-1] == Expansion.OUTER_ROUTE[-1], "Exit was moved")
		_check(first.modules.size() == first.points.size() - 1, "Module count mismatch")
		for i in range(first.modules.size() - 1):
			_check(first.modules[i].exit == first.modules[i + 1].entry, "Module connection gap")
			_check(
				first.modules[i].compatible_next.has(first.modules[i + 1].type),
				"Incompatible modules"
			)
	var crossing := PackedVector3Array(
		[Vector3(0, 0, 0), Vector3(50, 0, 50), Vector3(0, 0, 50), Vector3(50, 0, 0)]
	)
	_check(not Assembler.validate(crossing, []).is_empty(), "Crossing route was not rejected")
	var steep := PackedVector3Array([Vector3(0, 0, 0), Vector3(30, 20, 0), Vector3(60, 20, 0)])
	_check(not Assembler.validate(steep, []).is_empty(), "Steep module was not rejected")
	quit(1 if failed else 0)
