extends Control

@onready var panel = $Panel
@onready var label = $Panel/Label

var full_text := ""
var typing_speed := 0.12
var finished := false

func show_text(text: String) -> void:
	full_text = text
	label.text = ""
	finished = false
	
	await _type_text()
	finished = true


func _type_text() -> void:
	for i in full_text.length():
		label.text += full_text[i]
		await get_tree().create_timer(typing_speed).timeout
