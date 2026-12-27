# tutorial.gd
# Attach to the root Node2D of scenes/tutorial.tscn

extends Node2D

func _ready() -> void:
    # The scene already contains the UI; we just ensure it stays visible.
    pass

func _on_skip_pressed() -> void:
    # Return to the main menu or hide the tutorial.
    get_tree().change_scene_to_packed(
        preload("scenes/menu_title.tscn").get_scenes_to_load()[0]
    )