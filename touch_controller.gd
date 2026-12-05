extends Node3D
class_name TacticalTouchController
## Optional first-person look component, not used by the tactical overview demo.
@export var look_sensitivity: float = 0.005
@export var camera_node: Camera3D
@export var player_node: CharacterBody3D
var look_touch_index: int = -1

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if not event.pressed and event.index == look_touch_index:
			look_touch_index = -1
		elif event.pressed and look_touch_index == -1 and event.position.x > get_viewport().get_visible_rect().size.x / 2:
			look_touch_index = event.index
	elif event is InputEventScreenDrag and event.index == look_touch_index:
		if camera_node and player_node:
			player_node.rotate_y(-event.relative.x * look_sensitivity)
			camera_node.rotate_x(-event.relative.y * look_sensitivity)
			camera_node.rotation.x = clampf(camera_node.rotation.x, deg_to_rad(-80), deg_to_rad(80))
