# menu_title.gd
# Attach to the root Node2D of menu_title.tscn

extends Node2D

# ---- reference nodes (set automatically by _ready) ----------
@onready var game_title: RichTextLabel = $game_title
@onready var logo: Sprite2D = $logo
@onready var center: CenterContainer = $center
@onready var btn_start: Button = $center/btn_start
@onready var btn_options: Button = $center/btn_options
@onready var btn_credits: Button = $center/btn_credits

func _ready() -> void:
    # Ensure the title reads “Surviving Boko Terro”
    game_title.text = "Surviving Boko Terro"
    # optional: position logo if needed
    logo.position = Vector2(0, -150)

    # anchor the button container to the bottom‑center
    center.anchor_right = false
    center.anchor_bottom = true
    center.position = Vector2(0, 50)   # distance from bottom

    # wire up button signals
    btn_start.pressed.connect(_on_start_pressed)
    btn_options.pressed.connect(_on_options_pressed)
    btn_credits.pressed.connect(_on_credits_pressed)

func _on_start_pressed() -> void:
    # Switch to the main gameplay scene.
    get_tree().change_scene_to_packed(
        preload("scenes/main.tscn").get_scenes_to_load()[0]
    )

func _on_options_pressed() -> void:
    # TODO: open a simple options popup (volume, graphics quality, etc.)
    print("Options requested – not implemented yet")

func _on_credits_pressed() -> void:
    # TODO: show a RichTextLabel with version / license info
    print("Credits requested – not implemented yet")