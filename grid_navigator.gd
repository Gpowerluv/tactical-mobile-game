class_name TacticalGridNavigator
extends RefCounted
## Static 1 m A* grid, inflated by unit radius; Godot X/Z is the ground plane.
var grid := AStarGrid2D.new()

func _init(obstacles: Array[Vector3] = []) -> void:
	grid.region = Rect2i(-22, -16, 45, 33)
	grid.cell_size = Vector2.ONE
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for x in range(-22, 23):
		for z in range(-16, 17):
			for obstacle in obstacles:
				if absf(x - obstacle.x) <= 2.7 and absf(z - obstacle.z) <= 1.3:
					grid.set_point_solid(Vector2i(x, z))

func nearest_open(point: Vector2i) -> Vector2i:
	var clamped := Vector2i(clampi(point.x, -22, 22), clampi(point.y, -16, 16))
	if not grid.is_point_solid(clamped):
		return clamped
	for radius in range(1, 46):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				if maxi(absi(x), absi(y)) != radius:
					continue
				var candidate := clamped + Vector2i(x, y)
				if grid.region.has_point(candidate) and not grid.is_point_solid(candidate):
					return candidate
	return clamped

func find_path(start: Vector3, end: Vector3) -> PackedVector3Array:
	var from := nearest_open(Vector2i(roundi(start.x), roundi(start.z)))
	var to := nearest_open(Vector2i(roundi(end.x), roundi(end.z)))
	var result := PackedVector3Array()
	for cell in grid.get_id_path(from, to):
		result.append(Vector3(cell.x, 0.0, cell.y))
	return result
