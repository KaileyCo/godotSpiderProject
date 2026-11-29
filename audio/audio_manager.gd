extends Node


func play_sound(
	sound: AudioStream,
	volume_db: float = 0.0,
	pitch_scale: float = 1.0
) -> void:
	# Create a temporary audio player.
	var audio_player := AudioStreamPlayer.new()

	# Add it to the scene tree so it can play.
	add_child(audio_player)

	# Configure the sound.
	audio_player.stream = sound
	audio_player.volume_db = volume_db
	audio_player.pitch_scale = pitch_scale

	# Delete the temporary player after the sound finishes.
	audio_player.finished.connect(audio_player.queue_free)

	audio_player.play()
