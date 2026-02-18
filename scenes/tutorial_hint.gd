extends Control

signal tutorial_closed

@onready var panel: Panel = $Panel
@onready var label: Label = $Panel/Label
@onready var continue_btn: Button = $Panel/ContinueButton

var waiting_input := false


func _ready():
	visible = false
	
	if continue_btn:
		continue_btn.pressed.connect(_on_continue_pressed)


# =========================
# MOSTRAR TUTORIAL
# =========================
func show_hint(text: String):
	
	if not label:
		push_error("Label não encontrada no TutorialHint!")
		return
	
	label.text = text
	visible = true
	waiting_input = true
	
	# Garante foco no botão
	if continue_btn:
		continue_btn.grab_focus()


# =========================
# BOTÃO CONTINUAR
# =========================
func _on_continue_pressed():
	
	if not waiting_input:
		return
	
	waiting_input = false
	visible = false
	
	tutorial_closed.emit()
