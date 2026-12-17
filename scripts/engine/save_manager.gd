class_name TacticalSaveManager
extends RefCounted

const SAVE_PATH := "user://tactical_save_v1.json"

static func save_units(units: Array, path: String = SAVE_PATH, mission: Dictionary = {"intel_collected": false}) -> Error:
	if not mission.get("intel_collected", false) is bool:
		return ERR_INVALID_DATA
	var records: Array = []
	for unit in units:
		records.append({"id": unit.unit_id, "position": [unit.position.x, unit.position.z], "health": unit.health})
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	file.store_string(JSON.stringify({"version": 1, "units": records, "mission": mission}))
	file.close()
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

static func load_units(units: Array, path: String = SAVE_PATH) -> Error:
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return FileAccess.get_open_error()
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not data is Dictionary or data.get("version") != 1 or not data.get("units") is Array:
		return ERR_FILE_CORRUPT
	var mission: Variant = data.get("mission", {"intel_collected": false})
	if not mission is Dictionary or not mission.get("intel_collected", false) is bool:
		return ERR_FILE_CORRUPT
	var records: Array = data["units"]
	if records.size() != units.size():
		return ERR_FILE_CORRUPT
	var by_id: Dictionary = {}
	for unit in units:
		by_id[unit.unit_id] = unit
	# Validate everything before changing live state.
	var seen: Dictionary = {}
	for record in records:
		if not record is Dictionary:
			return ERR_FILE_CORRUPT
		var id: Variant = record.get("id")
		var pos: Variant = record.get("position")
		var hp: Variant = record.get("health")
		if not id is String or not by_id.has(id) or seen.has(id):
			return ERR_FILE_CORRUPT
		seen[id] = true
		if not pos is Array or pos.size() != 2:
			return ERR_FILE_CORRUPT
		for value in [pos[0], pos[1], hp]:
			if not (value is float or value is int) or not is_finite(float(value)):
				return ERR_FILE_CORRUPT
		if absf(float(pos[0])) > 22.0 or absf(float(pos[1])) > 16.0 or float(hp) < 0.0 or float(hp) > 100.0:
			return ERR_FILE_CORRUPT
	for record in records:
		var unit: TacticalUnit = by_id[record["id"]]
		unit.position = Vector3(record["position"][0], 0, record["position"][1])
		unit.health = float(record["health"])
		unit.moving = false
		unit.route.clear()
		unit.velocity = Vector3.ZERO
		unit.fire_at_will = false
		unit.cooldown = 0.0
		unit.refresh_label()
	return OK

static func read_mission(path: String = SAVE_PATH) -> Dictionary:
	# Caller must first successfully load_units(), which validates the complete file.
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"intel_collected": false}
	var data: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not data is Dictionary:
		return {"intel_collected": false}
	var mission: Variant = data.get("mission", {"intel_collected": false})
	if not mission is Dictionary or not mission.get("intel_collected", false) is bool:
		return {"intel_collected": false}
	return mission
