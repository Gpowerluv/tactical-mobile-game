extends Control
## Optional reusable menu component. The demo builds its HUD in tactical_world.gd.
class_name UICommandHUD
signal order_selected(order_type: String)
const AVAILABLE_ORDERS := ["MOVE", "HOLD", "BOUND", "FIRE_AT_WILL"]
var is_radial_open := false

func toggle_radial_menu() -> void:
	is_radial_open = not is_radial_open
	visible = is_radial_open

func close_radial_menu() -> void:
	is_radial_open = false
	hide()

func select_order(order_index: int) -> void:
	if order_index >= 0 and order_index < AVAILABLE_ORDERS.size():
		order_selected.emit(AVAILABLE_ORDERS[order_index])
		close_radial_menu()
