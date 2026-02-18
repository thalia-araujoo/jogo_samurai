extends Node2D
@onready var tutorial = get_tree().current_scene.get_node_or_null("CanvasLayer/TutorialHint")
func _ready():
	if tutorial:
		tutorial.show_hint(
			"A/D: mover   W: pular   J/ESPAÇO: atacar   L: abra/fecha inventário"
		)
	else:
		print("TutorialHint não encontrado!")
