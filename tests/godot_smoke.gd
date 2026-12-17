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
	check(scene != null, "main scene loads")
	if scene == null:
		quit(1)
		return
	var world = scene.instantiate()
	world.training_mode = true
	root.add_child(world)
	current_scene = world
	await physics_frame
	await physics_frame
	check(world.units.size() == 6, "six units spawned")
	var unit: TacticalUnit = world.units[0]
	check(unit.selected, "friendlies selected at startup")
	check(not unit.issue_order("INVALID"), "unknown order rejected")
	unit.issue_order("MOVE", Vector3(-5, 0, 6))
	for i in range(60):
		await physics_frame
	check(unit.position.z < 8.0, "unit physically moves")
	unit.issue_order("HOLD")
	var stopped := unit.position
	for i in range(3):
		await physics_frame
	check(unit.position.distance_to(stopped) < 0.01, "hold stops movement")
	unit.take_damage(25)
	check(unit.health == 75, "damage applied")
	unit.issue_order("FIRE_AT_WILL")
	check(unit.fire_at_will, "fire mode toggles on")
	unit.issue_order("FIRE_AT_WILL")
	check(not unit.fire_at_will, "fire mode toggles off")
	var path := "user://smoke_test_save.json"
	check(TacticalSaveManager.save_units(world.units, path) == OK, "save succeeds")
	unit.take_damage(25)
	check(TacticalSaveManager.load_units(world.units, path) == OK, "load succeeds")
	check(unit.health == 75, "save restores health")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string('{"version":1,"units":[]}')
	file.close()
	check(TacticalSaveManager.load_units(world.units, path) == ERR_FILE_CORRUPT, "invalid save rejected")
	check(unit.health == 75, "invalid save leaves live state unchanged")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	world.pending_order = "BOUND"
	world.command_destination(Vector3(0, 0, 8))
	check(world.bound_waiting.size() == 1, "bounding creates second wave")
	world._on_command("HOLD")
	check(world.bound_waiting.is_empty(), "hold cancels pending wave")
	# Clear lane to verify hitscan, damage, and target defeat in the real physics world.
	unit.position = Vector3(-18, 0, 8)
	var target: TacticalUnit = world.units[3]
	target.position = Vector3(-18, 0, 2)
	unit.cooldown = 0
	unit.fire_at_will = true
	for i in range(150):
		await physics_frame
	check(target.health == 0, "hitscan defeats unobstructed target")
	unit.take_damage(100)
	check(not unit.visible and unit.collision_layer == 0, "defeated unit hidden and noncolliding")
	check(not unit.issue_order("MOVE", Vector3.ZERO), "defeated unit ignores orders")
	var hud := UICommandHUD.new()
	root.add_child(hud)
	hud.toggle_radial_menu()
	hud.select_order(0)
	check(not hud.is_radial_open and not hud.visible, "menu selection closes logical and visual state")
	hud.queue_free()
	var touch := TacticalTouchController.new()
	root.add_child(touch)
	touch.look_touch_index = 3
	var release := InputEventScreenTouch.new()
	release.index = 3
	release.pressed = false
	release.position = Vector2(0, 0)
	touch._unhandled_input(release)
	check(touch.look_touch_index == -1, "touch released across screen midpoint clears ownership")
	touch.queue_free()
	var pool := TacticalAudioPool.new()
	pool.pool_size = 2
	root.add_child(pool)
	check(pool.players.size() == 2, "audio pool allocates bounded players")
	check(not pool.play_sound(null), "audio pool rejects missing stream")
	pool.queue_free()
	print("Godot smoke: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
