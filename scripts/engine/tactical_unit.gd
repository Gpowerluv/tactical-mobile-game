# scripts/engine/tactical_unit.gd
# Attach to a CharacterBody3D that has a MeshInstance3D child called "Mesh"
# and optionally a Node3D child called "CoverIndicator".

class_name TacticalUnit

extends CharacterBody3D

const MAX_AP = 3               # actions per turn
const MOVE_COST = 1
const FIRE_COST = 2

export var soldier_name: String = "Operator"
export var hp: int = 100
export var max_hp: int = 100

# ------- Gear slots (placeholder strings) -----------------
export var uniform_name: String = "Camo Uniform"
export var vest_name: String = "Light Vest"
export var helmet_name: String = "Combat Helmet"

# ------- Stance enumeration -------------------------------
enum Stance { STAND, CROUCH, PRONE }
var stance: Stance = Stance.STAND

# ------- Action Points ------------------------------------
var ap: int = MAX_AP

# ------- Cover & detection --------------------------------
var is_in_cover: bool = false
var cover_normal: Vector3 = Vector3.UP

# ------- Visibility / detection radius --------------------
var sight_radius: float = 12.0   # metres
var hearing_radius: float = 8.0

# ------- Way‑point handling (group move) -----------------
var waypoints: Array[Vector3] = []   # global positions
var current_waypoint_index: int = 0

# ----------------------------------------------------------------
func _ready() -> void:
    # Initialise AP and stance
    ap = MAX_AP
    
    # Optional: find the cover indicator node if it exists
    var ci = get_node_or_null("CoverIndicator")
    if ci:
        ci.visible = False

    # Load default materials (you can replace later)
    var mesh = get_node("Mesh")
    if not mesh.material_override:
        mesh.material_override = MeshInstance3D.default_material

# ----------------------------------------------------------------
# #####  INPUT / UI #####
# ----------------------------------------------------------------
func _physics_process(delta: float) -> void:
    # Simple per‑frame behaviour – you’ll probably drive most of this
    # from an UI / command interface, but keep the AP regen & stance logic.
    regen_ap(delta)
    update_stance_effects()

# ----------------------------------------------------------------
# #####  TURN MANAGEMENT #####
# ----------------------------------------------------------------
func start_turn() -> void:
    """Call at the beginning of a player's turn."""
    ap = MAX_AP
    stance = Stance.STAND          # reset to standing at turn start
    waypoints.clear()
    current_waypoint_index = 0
    print("[TURN] $soldier_name starts turn with $MAX_AP AP".format())

# ----------------------------------------------------------------
# #####  ACTION POINTS #####
# ----------------------------------------------------------------
func spend_ap(cost: int) -> bool:
    if ap >= cost:
        ap -= cost
        return True
    return False

func regen_ap(delta: float) -> void:
    # Very simple regen: 1 AP per second when below max
    if ap < MAX_AP:
        ap = min(MAX_AP, ap + delta)

# ----------------------------------------------------------------
# #####  STANCE & MOVEMENT SPEED #####
# ----------------------------------------------------------------
func set_stance(new_stance: Stance) -> void:
    stance = new_stance
    # Adjust movement speed factor (example values)
    var speed_mod: float
    match stance:
        Stance.STAND:   speed_mod = 1.0
        Stance.CROUCH:  speed_mod = 0.7
        Stance.PRONE:   speed_mod = 0.5
    # You can multiply your global move speed by speed_mod here.
    print("[STANCE] $soldier_name is now $stance (speed $speed_mod)".format())

# Effect on accuracy (you can tie this to your shooting code)
func get_accuracy_modifier() -> float:
    match stance:
        Stance.STAND:   return 1.0
        Stance.CROUCH:  return 0.85
        Stance.PRONE:   return 0.70
    return 1.0

# ----------------------------------------------------------------
# #####  COVER DETECTION (simple ray‑cast) #####
# ----------------------------------------------------------------
func detect_cover() -> void:
    # Cast a short ray downwards from the unit’s position.
    var ray_start = global_position + Vector3(0, 2, 0)   # 2 m above feet
    var ray_dir = Vector3(0, -1, 0)                     # straight down
    var ray_length = 3.0                                 # how far we look for cover
    
    var space_state = get_world_3d().direct_space_state
    var query_param = PhysicsRayQueryParameters3D.create(ray_start, ray_dir, ray_length)
    var query_result = space_state.intersect_point(query_param)
    
    if query_result:
        var hit_node = query_result.get_collider()
        # Very naive check: if we hit anything we consider it cover.
        # In a real project you would have a "Cover" layer or a tag.
        is_in_cover = True
        cover_normal = query_result.normal
        # Show a little indicator (if you have a "CoverIndicator" node)
        var ci = get_node_or_null("CoverIndicator")
        if ci:
            ci.visible = True
            ci.global_position = hit_node.global_position
    else:
        is_in_cover = False
        var ci = get_node_or_null("CoverIndicator")
        if ci:
            ci.visible = False

# ----------------------------------------------------------------
# #####  WAY‑POINT / GROUP MOVE #####
# ----------------------------------------------------------------
func add_waypoint(position: Vector3) -> void:
    """Call when player shift‑clicks on the ground."""
    waypoints.append(position)
    current_waypoint_index = waypoints.size() - 1
    print("[WAYPOINT] Added waypoint #$current_waypoint_index at $position".format())

func proceed_to_next_waypoint() -> void:
    """Called each frame (or via a signal) to move toward the next waypoint."""
    if waypoints.is_empty():
        return
    
    if current_waypoint_index >= waypoints.size():
        # All waypoints done – stop moving.
        velocity = Vector3.ZERO
        return
    
    var target = waypoints[current_waypoint_index]
    var direction = (target - global_position).normalized()
    
    # Apply speed modified by stance
    var speed = MOVE_SPEED * get_accuracy_modifier()   # you define MOVE_SPEED elsewhere
    velocity = direction * speed
    
    # Simple arrival test
    if (global_position - target).length() < 0.1:
        current_waypoint_index += 1
        if current_waypoint_index >= waypoints.size():
            velocity = Vector3.ZERO
            print("[MOVE] Waypoint sequence finished for $soldier_name".format())

# ----------------------------------------------------------------
# #####  FIRING (hitscan) #####
# ----------------------------------------------------------------
func try_fire(target_position: Vector3) -> bool:
    """Attempt to fire at a world position. Returns true if a hit was registered."""
    if not spend_ap(FIRE_COST):
        print("[ACTION] Not enough AP to fire!")
        return False
    
    # Simple hitscan – cast from unit’s eye towards target
    var eye_pos = global_position + Vector3(0, 1.6, 0)   # approximate eye height
    var to_target = (target_position - eye_pos).normalized()
    var distance = (target_position - eye_pos).length()
    
    var space_state = get_world_3d().direct_space_state
    var params = PhysicsRayQueryParameters3D.create(eye_pos, to_target * distance)
    var result = space_state.intersect_point(params)
    
    if result:
        var hit_node = result.get_collider()
        # For demo purposes just print what we hit
        print("[FIRE] $soldier_name hit $hit_node")
        # You can deal damage, play tracers, etc. here
        return True
    else:
        print("[FIRE] $soldier_name missed")
        return False

# ----------------------------------------------------------------
# #####  MOVE (simple continuous motion) #####
# ----------------------------------------------------------------
var MOVE_SPEED: float = 4.0   # units per second – tweak for your map scale

func _physics_process(delta: float) -> void:
    # AP regeneration (very simple)
    if ap < MAX_AP:
        ap = min(MAX_AP, ap + delta)   # 1 AP per second

    # If the player has given a move order, handle waypoint progression
    proceed_to_next_waypoint()
    
    # Apply velocity (character body will move automatically if
    # `move_and_slide` is called in the parent scene or here).
    # Example:
    #   move_and_slide(velocity * delta)

# ----------------------------------------------------------------
# #####  DEBUG / EDITOR #####
# ----------------------------------------------------------------
func _draw() -> void:
    # Draw the sight radius in the editor (only visible in the editor)
    if Engine.is_editor_hint():
        draw_circle(global_position, sight_radius, False, Color(1, 0, 0, 0.2))