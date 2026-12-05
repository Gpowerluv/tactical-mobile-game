extends SceneTree
var checks := 0
var failures := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("FAIL: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var scene := load("res://scenes/main.tscn") as PackedScene
	var world = scene.instantiate()
	world.training_mode = true
	root.add_child(world)
	current_scene = world
	await physics_frame
	await physics_frame
	var navigator: TacticalGridNavigator = world.navigator
	var path := navigator.find_path(Vector3(-9, 0, 5), Vector3(-9, 0, -5))
	check(path.size() > 10, "A* finds detour around cover")
	var clear := true
	for point in path:
		if navigator.grid.is_point_solid(Vector2i(roundi(point.x), roundi(point.z))):
			clear = false
	check(clear, "path never crosses inflated obstacles")
	check(not navigator.find_path(Vector3.ZERO, Vector3(-9, 0, 0)).is_empty(), "target inside cover snaps to walkable cell")
	var clamped := navigator.find_path(Vector3.ZERO, Vector3(100, 0, 100))
	check(clamped[clamped.size() - 1] == Vector3(22, 0, 16), "out-of-bounds destination clamped")
	var unit: TacticalUnit = world.units[0]
	unit.position = Vector3(-9, 0, 5)
	unit.issue_order("MOVE", Vector3(-9, 0, -5))
	var max_detour := 0.0
	for i in range(400):
		await physics_frame
		max_detour = maxf(max_detour, absf(unit.position.x + 9))
	check(max_detour >= 2.7, "physical unit takes side route around cover")
	check(unit.position.distance_to(Vector3(-9, 0, -5)) < 0.4, "physical unit reaches destination behind cover")
	unit.issue_order("MOVE", Vector3(-9, 0, -9))
	world._on_command("PAUSE")
	check(world.simulation_paused and not unit.is_physics_processing(), "pause disables unit simulation")
	var paused_position := unit.position
	for i in range(10):
		await physics_frame
	check(unit.position == paused_position, "unit remains stationary while paused")
	world.command_destination(Vector3.ZERO)
	check(unit.destination == Vector3(-9, 0, -9), "movement input ignored while paused")
	world._on_command("PAUSE")
	check(not world.simulation_paused and unit.is_physics_processing(), "resume restores simulation")
	unit.issue_order("HOLD")
	# Clear-lane enemy response, with player auto-fire deliberately disabled.
	world.training_mode = false
	unit.position = Vector3(-18, 0, 8)
	var enemy: TacticalUnit = world.units[3]
	enemy.position = Vector3(-18, 0, 2)
	enemy.fire_at_will = true
	unit.fire_at_will = false
	world._update_enemy_ai()
	for i in range(90):
		await physics_frame
	check(unit.health < 100, "enemy returns fire and damages a friendly")
	check(not enemy.moving, "enemy holds an unobstructed firing position")
	enemy.position = Vector3(-18, 0, -5)
	world._update_enemy_ai()
	check(enemy.moving, "enemy pursues a detected out-of-position friendly")
	world.training_mode = true
	for candidate in world.units:
		candidate.issue_order("HOLD")
		candidate.fire_at_will = false
	# Verify mission state persists and malformed metadata is rejected.
	var save_path := "user://mission_test_save.json"
	check(TacticalSaveManager.save_units(world.units, save_path, {"intel_collected": true}) == OK, "mission metadata saves")
	check(TacticalSaveManager.read_mission(save_path).get("intel_collected") == true, "mission metadata reads")
	var file := FileAccess.open(save_path, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(file.get_as_text())
	file.close()
	data["mission"] = {"intel_collected": "not a bool"}
	file = FileAccess.open(save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	var old_health := unit.health
	check(TacticalSaveManager.load_units(world.units, save_path) == ERR_FILE_CORRUPT, "malformed mission metadata rejected")
	check(unit.health == old_health, "invalid mission metadata does not mutate units")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	unit.position = world.INTEL_POSITION
	world._evaluate_mission()
	check(world.intel_collected and not world.intel_marker.visible, "intel pickup updates objective and visual")
	check(world.mission_result.is_empty(), "intel pickup alone does not win")
	for i in range(3):
		world.units[i].position = world.EXTRACTION_POSITION + Vector3(i - 1, 0, 0)
	world._evaluate_mission()
	check(world.mission_result == "VICTORY", "returning all survivors wins")
	check(not unit.is_physics_processing(), "victory stops unit simulation")
	world.queue_free()
	await process_frame
	var loss_world = scene.instantiate()
	loss_world.training_mode = true
	root.add_child(loss_world)
	current_scene = loss_world
	for i in range(3):
		loss_world.units[i].take_damage(100)
	loss_world._evaluate_mission()
	check(loss_world.mission_result == "DEFEAT", "squad elimination loses")
	check(not loss_world.units[3].is_physics_processing(), "defeat stops enemy simulation")
	loss_world._on_command("PAUSE")
	check(not loss_world.simulation_paused, "terminal state cannot be unpaused into gameplay")
	print("Godot mission: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
