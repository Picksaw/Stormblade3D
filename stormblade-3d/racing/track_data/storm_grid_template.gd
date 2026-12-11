extends RefCounted
## Original authored Storm Grid P-shaped closed route, in local world units.

const TrackData = preload("res://racing/track_data/track_data.gd")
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


static func create(track_width: float = 14.0):
	var data = TrackData.new()
	if not data.configure(
		PackedVector3Array(ROUTE),
		track_width,
		{"id": "storm_grid", "name": "Storm Grid", "closed": true}
	):
		push_error("Invalid Storm Grid template")
		return null
	return data
