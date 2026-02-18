extends Control

@onready var anim: AnimationPlayer = $AnimationPlayer

func _ready():
	visible = false

func play_victory():
	visible = true
	anim.play("show")
