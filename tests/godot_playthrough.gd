extends SceneTree
## Black-box mission check: no teleporting, artificial health changes, or disabled AI.
var failures := 0
var checks := 0

func check(value: bool, message: String) -> void:
	checks += 1
	if not value:
		failures += 1
		push_error("FAIL: " + message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var world = load("res://scenes/main.tscn").instantiate()
	root.add_child(world)
	current_scene = world
	await physics_frame
	await physics_frame
	world.command_destination(world.INTEL_POSITION)
	for i in range(1500):
		await physics_frame
		if world.intel_collected or not world.mission_result.is_empty():
			break
	check(world.intel_collected, "squad reaches intel through live combat")
	check(world.mission_result != "DEFEAT", "squad survives objective phase")
	world.select_all()
	world.command_destination(world.EXTRACTION_POSITION)
	for i in range(1500):
		await physics_frame
		if not world.mission_result.is_empty():
			break
	check(world.mission_result == "VICTORY", "squad returns and completes mission")
	var enemy_shots_landed := false
	for unit in world.units:
		if unit.friendly and unit.health < 100.0:
			enemy_shots_landed = true
	check(enemy_shots_landed, "enemy combat participated in the playthrough")
	print("Godot playthrough: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
