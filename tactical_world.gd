extends Node3D
## Playable single-player mission. Networking is deliberately outside this prototype.
const UnitScene := preload("res://scenes/unit.tscn")
var units: Array[TacticalUnit] = []
var camera: Camera3D
var status: Label
var selection_label: Label
var pending_order: String = "MOVE"
var bound_waiting: Array[TacticalUnit] = []
var bound_leading: Array[TacticalUnit] = []
var bound_target := Vector3.ZERO
@export var training_mode: bool = false
const COVER_POSITIONS: Array[Vector3] = [Vector3(-9, 0.7, 0), Vector3(0, 0.7, -3), Vector3(10, 0.7, 3)]
const INTEL_POSITION := Vector3(0, 0, -13)
const EXTRACTION_POSITION := Vector3(0, 0, 13)
var navigator: TacticalGridNavigator
var intel_collected := false
var mission_result := ""
var simulation_paused := false
var ai_timer := 0.0
var objective_label: Label
var intel_marker: MeshInstance3D
var command_buttons: Dictionary = {}
var tone_pool: TacticalAudioPool
var shot_sound: AudioStreamWAV

func _ready() -> void:
	navigator = TacticalGridNavigator.new(COVER_POSITIONS)
	_build_map()
	_build_hud()
	_spawn_units()
	select_all()
	_build_audio()
	_update_objective()

func _build_map() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101c29")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a2bdd0")
	env.ambient_light_energy = 0.65
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.2
	add_child(sun)
	camera = Camera3D.new()
	camera.position = Vector3(0, 34, 28)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 44
	camera.v_offset = 3.0
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	_box(Vector3(0, -0.25, 0), Vector3(48, 0.5, 36), Color("243e46"))
	for x in range(-24, 25, 4):
		_visual_box(Vector3(x, 0.006, 0), Vector3(0.025, 0.01, 36), Color("35545b"))
	for z in range(-18, 19, 4):
		_visual_box(Vector3(0, 0.008, z), Vector3(48, 0.01, 0.025), Color("35545b"))
	for pos in COVER_POSITIONS:
		_box(pos, Vector3(4, 1.4, 1.2), Color("77847b"))
	intel_marker = _visual_box(INTEL_POSITION + Vector3.UP * 0.5, Vector3(0.9, 1.0, 0.9), Color("f5d776"))
	_visual_box(EXTRACTION_POSITION + Vector3.UP * 0.025, Vector3(8, 0.05, 8), Color("2b887a"))
	var beacon := Label3D.new()
	beacon.text = "EXTRACTION"
	beacon.position = EXTRACTION_POSITION + Vector3.UP * 0.15
	beacon.rotation_degrees.x = -90
	beacon.pixel_size = 0.035
	beacon.font_size = 32
	add_child(beacon)

func _visual_box(pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var visual := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	visual.material_override = material
	visual.position = pos
	add_child(visual)
	return visual

func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	_visual_box(pos, size, color)
	var body := StaticBody3D.new()
	var collider := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collider.shape = shape
	body.position = pos
	body.add_child(collider)
	add_child(body)

func _build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	canvas.add_child(margin)
	var panel := PanelContainer.new()
	margin.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var title := Label.new()
	title.text = "TMS  /  OPERATION SILENT GRID"
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)
	selection_label = Label.new()
	column.add_child(selection_label)
	objective_label = Label.new()
	column.add_child(objective_label)
	var buttons := HFlowContainer.new()
	column.add_child(buttons)
	for command in ["ALL", "MOVE", "HOLD", "BOUND", "FIRE_AT_WILL", "SAVE", "LOAD", "PAUSE", "RESET"]:
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.text = command.replace("_", " ")
		button.custom_minimum_size = Vector2(96, 48)
		button.pressed.connect(_on_command.bind(command))
		buttons.add_child(button)
		command_buttons[command] = button
	status = Label.new()
	status.text = "Tap a teal unit to select; tap ground to move. Gold rings = selected."
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status)
	var help := Label.new()
	help.text = "Shift-click: add units | A: all | H: hold | F: fire toggle | Space: pause | Red units return fire."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(help)

func _spawn_units() -> void:
	for i in range(6):
		var unit: TacticalUnit = UnitScene.instantiate()
		unit.friendly = i < 3
		unit.unit_id = ["Alpha", "Bravo", "Charlie", "Sentry 1", "Sentry 2", "Sentry 3"][i]
		unit.pathfinder = navigator.find_path
		unit.fire_at_will = not training_mode
		unit.health_changed.connect(_on_health_changed)
		unit.position = Vector3((i % 3 - 1) * 5, 0, 9 if i < 3 else -10)
		units.append(unit)
		add_child(unit)

func select_all() -> void:
	for unit in units:
		unit.set_selected(unit.friendly and unit.health > 0.0)
	_update_selection()

func _update_selection() -> void:
	var names := PackedStringArray()
	for unit in units:
		if unit.selected and unit.health > 0.0:
			names.append(unit.unit_id)
	selection_label.text = "Selected: " + (", ".join(names) if not names.is_empty() else "none")

func _on_command(command: String) -> void:
	if command == "PAUSE":
		if not mission_result.is_empty():
			return
		simulation_paused = not simulation_paused
		_apply_simulation_state()
		status.text = "Paused. Press PAUSE or Space to resume." if simulation_paused else "Mission resumed."
		return
	if (simulation_paused or not mission_result.is_empty()) and command not in ["LOAD", "RESET"]:
		return
	match command:
		"ALL":
			select_all()
		"MOVE", "BOUND":
			pending_order = command
			status.text = command + ": tap a destination on the ground."
		"HOLD", "FIRE_AT_WILL":
			bound_waiting.clear()
			bound_leading.clear()
			for unit in units:
				if unit.selected:
					unit.issue_order(command)
			status.text = "Order: " + command
			if command == "FIRE_AT_WILL":
				var armed := 0
				var count := 0
				for unit in units:
					if unit.selected and unit.health > 0:
						count += 1
						armed += 1 if unit.fire_at_will else 0
				status.text = "Auto-fire enabled on %d of %d selected units." % [armed, count]
		"SAVE":
			var result := TacticalSaveManager.save_units(units, TacticalSaveManager.SAVE_PATH, {"intel_collected": intel_collected})
			status.text = "Saved locally." if result == OK else "Save failed: " + error_string(result)
		"LOAD":
			var result := TacticalSaveManager.load_units(units)
			if result == OK:
				bound_waiting.clear()
				bound_leading.clear()
				intel_collected = TacticalSaveManager.read_mission().get("intel_collected", false)
				mission_result = ""
				simulation_paused = false
				for unit in units:
					unit.fire_at_will = not training_mode and unit.health > 0
				_apply_simulation_state()
				_update_objective()
				select_all()
			status.text = "Loaded local save." if result == OK else "Load failed: " + error_string(result)
		"RESET":
			if current_scene_is_self():
				get_tree().reload_current_scene()

func command_destination(target: Vector3) -> void:
	if simulation_paused or not mission_result.is_empty():
		return
	bound_waiting.clear()
	bound_leading.clear()
	var selected_units: Array[TacticalUnit] = []
	for unit in units:
		if unit.selected and unit.health > 0.0:
			selected_units.append(unit)
	if selected_units.is_empty():
		status.text = "Select a friendly unit first."
		return
	for i in range(selected_units.size()):
		var unit := selected_units[i]
		var offset := Vector3((i - (selected_units.size() - 1) / 2.0) * 1.7, 0, 0)
		if pending_order == "BOUND" and i % 2 == 1:
			unit.issue_order("HOLD")
			bound_waiting.append(unit)
		else:
			unit.issue_order("MOVE", target + offset)
			bound_leading.append(unit)
	bound_target = target
	status.text = "%s: %d units ordered. Routing around cover." % [pending_order, selected_units.size()]
	pending_order = "MOVE"

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: _on_command("PAUSE")
			KEY_A: select_all()
			KEY_H: _on_command("HOLD")
			KEY_F: _on_command("FIRE_AT_WILL")
	if simulation_paused or not mission_result.is_empty():
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var origin := camera.project_ray_origin(event.position)
		var end := origin + camera.project_ray_normal(event.position) * 200
		var query := PhysicsRayQueryParameters3D.create(origin, end)
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return
		var collider: Object = hit["collider"]
		if collider is TacticalUnit:
			if collider.friendly and collider.health > 0.0:
				if not event.shift_pressed:
					for unit in units:
						unit.set_selected(false)
				collider.set_selected(not collider.selected)
				_update_selection()
		else:
			command_destination(hit["position"])

func _physics_process(delta: float) -> void:
	if simulation_paused or not mission_result.is_empty():
		return
	if not training_mode:
		ai_timer -= delta
		if ai_timer <= 0:
			ai_timer = 0.8
			_update_enemy_ai()
		_evaluate_mission()
		if not mission_result.is_empty():
			return
	if not bound_waiting.is_empty():
		var all_stopped := true
		for unit in bound_leading:
			if unit.moving:
				all_stopped = false
		if all_stopped:
			for i in range(bound_waiting.size()):
				bound_waiting[i].issue_order("MOVE", bound_target + Vector3(0, 0, 2.0 + i * 1.7))
			bound_waiting.clear()
			bound_leading.clear()
	for unit in units:
		if not unit.fire_at_will or unit.health <= 0 or unit.cooldown > 0:
			continue
		if training_mode and not unit.friendly:
			continue
		for target in units:
			if target.friendly == unit.friendly or target.health <= 0:
				continue
			var distance := unit.position.distance_to(target.position)
			if distance > (25.0 if unit.friendly else 18.0) or distance < 0.01:
				continue
			if _has_line_of_sight(unit, target):
				target.take_damage(25.0 if unit.friendly else 8.0)
				unit.cooldown = 0.6 if unit.friendly else 1.15
				_tracer(unit.position + Vector3.UP, target.position + Vector3.UP)
				if not training_mode:
					tone_pool.play_sound(shot_sound)
				break

func _has_line_of_sight(unit: TacticalUnit, target: TacticalUnit) -> bool:
	var query := PhysicsRayQueryParameters3D.create(unit.position + Vector3.UP, target.position + Vector3.UP)
	query.exclude = [unit.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit["collider"] == target

func _update_enemy_ai() -> void:
	for unit in units:
		if unit.friendly or unit.health <= 0:
			continue
		var nearest: TacticalUnit = null
		var best_distance := INF
		for candidate in units:
			if candidate.friendly and candidate.health > 0:
				var distance := unit.position.distance_to(candidate.position)
				if distance < best_distance:
					best_distance = distance
					nearest = candidate
		if nearest == null:
			continue
		if best_distance < 10 and _has_line_of_sight(unit, nearest):
			unit.issue_order("HOLD")
		elif best_distance < 20:
			unit.issue_order("MOVE", nearest.position)

func _on_health_changed(_unit: TacticalUnit) -> void:
	_update_selection()

func _apply_simulation_state() -> void:
	var active := not simulation_paused and mission_result.is_empty()
	for unit in units:
		unit.set_physics_process(active)
	for command in command_buttons:
		var button: Button = command_buttons[command]
		button.disabled = not active and command not in ["PAUSE", "LOAD", "RESET"]
	command_buttons["PAUSE"].text = "RESUME" if simulation_paused else "PAUSE"

func _evaluate_mission() -> void:
	var survivors: Array[TacticalUnit] = []
	for unit in units:
		if unit.friendly and unit.health > 0:
			survivors.append(unit)
	if survivors.is_empty():
		mission_result = "DEFEAT"
	else:
		for unit in survivors:
			if not intel_collected and unit.position.distance_to(INTEL_POSITION) < 2.0:
				intel_collected = true
				status.text = "Intel secured. Return all surviving units to the teal extraction zone."
		if intel_collected:
			var squad_extracted := true
			for unit in survivors:
				if unit.position.distance_to(EXTRACTION_POSITION) >= 4.0:
					squad_extracted = false
			if squad_extracted:
				mission_result = "VICTORY"
	_update_objective()
	if not mission_result.is_empty():
		bound_waiting.clear()
		bound_leading.clear()
		_apply_simulation_state()
		status.text = mission_result + " — " + ("Intel extracted. Mission complete!" if mission_result == "VICTORY" else "Squad lost. Try a different route.") + " Press RESET to replay or LOAD to restore."

func _update_objective() -> void:
	intel_marker.visible = not intel_collected
	objective_label.text = "Objective: " + ("Return all survivors to the teal extraction zone" if intel_collected else "Reach the gold intel crate on the north side")

func current_scene_is_self() -> bool:
	return get_tree().current_scene == self

func _build_audio() -> void:
	tone_pool = TacticalAudioPool.new()
	tone_pool.pool_size = 6
	add_child(tone_pool)
	# Short deterministic synthesized effect: no external audio dependency.
	shot_sound = AudioStreamWAV.new()
	shot_sound.format = AudioStreamWAV.FORMAT_8_BITS
	shot_sound.mix_rate = 22050
	var samples := PackedByteArray()
	for i in range(1500):
		var envelope := 1.0 - float(i) / 1500.0
		var wave := sin(float(i) * 2.3) * sin(float(i) * 0.37)
		samples.append(int(wave * envelope * 50.0) & 255)
	shot_sound.data = samples

func _tracer(start: Vector3, end: Vector3) -> void:
	var visual := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.025
	mesh.bottom_radius = 0.025
	mesh.height = start.distance_to(end)
	visual.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ffe092")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	visual.material_override = material
	visual.position = (start + end) / 2
	visual.quaternion = Quaternion(Vector3.UP, (end - start).normalized())
	add_child(visual)
	get_tree().create_timer(0.08).timeout.connect(visual.queue_free)
