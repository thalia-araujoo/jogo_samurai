extends Node2D

@export var dojo_scene_path: String = "res://scenes/dojo_fase2.tscn"

@onready var hud = $HUD
@onready var tutorial = $CanvasLayer/TutorialHint

var player
var intro_waiting := true


func _ready() -> void:
	await get_tree().process_frame
	
	player = get_tree().get_first_node_in_group("player")

	if player:
		player.set_physics_process(false) # 🔒 trava jogador

	if hud:
		hud.show_message(
			"O Dojo das Sombras aguarda --->.\nAtravesse o mar de aprendizes e encare a própria escuridão.\n\n[Pressione ENTER para aceitar seu destino]."
		)


func _process(delta):

	if intro_waiting and Input.is_action_just_pressed("confirm"):
		
		intro_waiting = false
		
		if hud:
			hud.hide_message()
		
		_show_controls_tutorial()


# =========================
# MOSTRAR TUTORIAL E ESPERAR BOTÃO
# =========================
func _show_controls_tutorial() -> void:

	if not tutorial:
		if player:
			player.set_physics_process(true)
		return

	tutorial.show_hint(
		"A/D: mover   W: pular  J/ESPAÇO: atacar   L: abrir/fechar inventário"
	)

	# 🔥 ESPERA clicar no botão continuar
	await tutorial.tutorial_closed

	# 🔓 Libera jogador só depois
	if player:
		player.set_physics_process(true)
