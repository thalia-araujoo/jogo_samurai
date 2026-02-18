extends Control

@onready var btn_retry = $Center/VBox/BtnRetry
@onready var btn_quit = $Center/VBox/BtnQuit

func _ready():
	btn_retry.pressed.connect(_on_retry_pressed)
	btn_quit.pressed.connect(_on_quit_pressed)


# =========================
# REINICIAR FASE
# =========================
func _on_retry_pressed():

	if GameState.last_scene_path != "":
		get_tree().change_scene_to_file(GameState.last_scene_path)
	else:
		print("Cena anterior não encontrada!")


# =========================
# DESISTIR
# =========================
func _on_quit_pressed():
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")
