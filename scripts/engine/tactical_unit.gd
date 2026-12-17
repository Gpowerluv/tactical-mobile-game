class_name TacticalUnit
extends CharacterBody3D
## Engine-independent order contract: MOVE, HOLD, BOUND, FIRE_AT_WILL.
signal health_changed(unit: TacticalUnit)

@export var unit_id: String = "Alpha"
@export var friendly: bool = true
@export var speed: float = 5.0
var health: float = 100.0
var destination: Vector3
var moving: bool = false
var fire_at_will: bool = false
var cooldown: float = 0.0
var selected: bool = false
var pathfinder: Callable
var route := PackedVector3Array()
var route_index: int = 0
var stalled_seconds: float = 0.0
var previous_position := Vector3.ZERO
var marker: MeshInstance3D
var label: Label3D

func _ready() -> void:
	destination = position
	previous_position = position
	add_to_group("tactical_units")
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.45
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	var body := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = 0.45
	mesh.height = 1.8
	body.mesh = mesh
	body.position.y = 0.9
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("32c9a5") if friendly else Color("eb795f")
	body.material_override = material
	add_child(body)
	marker = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 0.55
	ring.outer_radius = 0.68
	marker.mesh = ring
	marker.position.y = 0.06
	var highlight := StandardMaterial3D.new()
	highlight.albedo_color = Color("f5d776")
	highlight.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker.material_override = highlight
	marker.visible = selected
	add_child(marker)
	label = Label3D.new()
	label.position.y = 2.35
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 32
	label.pixel_size = 0.025
	add_child(label)
	refresh_label()

func set_selected(value: bool) -> void:
	selected = value
	if is_instance_valid(marker):
		marker.visible = value

func issue_order(order: String, target: Vector3 = Vector3.ZERO) -> bool:
	if health <= 0.0:
		return false
	match order:
		"MOVE", "BOUND":
			destination = Vector3(clampf(target.x, -22.0, 22.0), 0.0, clampf(target.z, -16.0, 16.0))
			route = pathfinder.call(position, destination) if pathfinder.is_valid() else PackedVector3Array([destination])
			if route.is_empty():
				return false
			destination = route[route.size() - 1]
			route_index = 0
			stalled_seconds = 0.0
			moving = true
		"HOLD":
			moving = false
			route.clear()
			velocity = Vector3.ZERO
		"FIRE_AT_WILL":
			fire_at_will = not fire_at_will
		_:
			return false
	return true

func _physics_process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if health <= 0.0:
		return
	if moving:
		while route_index < route.size() and position.distance_to(route[route_index]) < 0.18:
			route_index += 1
		if route_index >= route.size():
			moving = false
			velocity = Vector3.ZERO
			return
		var offset := route[route_index] - position
		offset.y = 0.0
		var desired := offset.normalized() * minf(speed, offset.length() / delta)
		# Local separation supplements static cover pathfinding.
		for other in get_tree().get_nodes_in_group("tactical_units"):
			if other == self or other.health <= 0.0:
				continue
			var away: Vector3 = position - other.position
			away.y = 0
			var distance: float = away.length()
			if distance > 0.01 and distance < 1.15:
				desired += away.normalized() * (1.15 - distance) * 4.0
		velocity = desired.limit_length(speed)
		move_and_slide()
		position.y = 0.0
		if position.distance_to(previous_position) < 0.005:
			stalled_seconds += delta
		else:
			stalled_seconds = 0.0
		previous_position = position
		# Never leave a pending bound wave waiting indefinitely for a jammed unit.
		if stalled_seconds > 4.0:
			moving = false
			velocity = Vector3.ZERO
	else:
		velocity = Vector3.ZERO

func take_damage(amount: float) -> void:
	if amount <= 0.0 or health <= 0.0:
		return
	health = maxf(0.0, health - amount)
	if health == 0.0:
		moving = false
		fire_at_will = false
		velocity = Vector3.ZERO
		set_selected(false)
	refresh_label()
	health_changed.emit(self)

func refresh_label() -> void:
	if is_instance_valid(label):
		label.text = "%s\n%d HP" % [unit_id, int(health)]
	visible = health > 0.0
	collision_layer = 1 if health > 0.0 else 0
