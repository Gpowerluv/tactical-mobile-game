class_name TacticalAudioPool
extends Node
## Optional bounded nonspatial audio pool; no audio assets are required by the demo.
@export_range(1, 64) var pool_size: int = 10
var players: Array[AudioStreamPlayer] = []

func _ready() -> void:
	for i in range(pool_size):
		var player := AudioStreamPlayer.new()
		add_child(player)
		players.append(player)

func play_sound(stream: AudioStream) -> bool:
	if stream == null:
		return false
	for player in players:
		if not player.playing:
			player.stream = stream
			player.play()
			return true
	return false
