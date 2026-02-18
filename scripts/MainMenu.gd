extends Control

@onready var audio := get_tree().get_root().get_node_or_null("Menu/Audio")

func _ready() -> void:
	$Center/VBox/Start.pressed.connect(_start)
	$Center/VBox/Quit.pressed.connect(_quit)

func _start() -> void:
	if audio: audio.play_sfx("res://assets/sfx/select.wav")
	get_tree().change_scene_to_file("res://scenes/Prologue.tscn")

func _quit() -> void:
	get_tree().quit()
