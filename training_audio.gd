extends Node
const CUES = {
	"charge": preload("res://art/audio/charge.wav"),
	"swing": preload("res://art/audio/swing.wav"),
	"board_hit": preload("res://art/audio/board_hit.wav"),
	"success": preload("res://art/audio/success.wav"),
}

func play_cue(cue: String) -> void:
	var voice := AudioStreamPlayer.new()
	voice.stream = CUES[cue]
	voice.volume_db = -5
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()
