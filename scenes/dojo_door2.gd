extends Node2D

@onready var area: Area2D = $Area2D
@onready var hud = get_tree().get_first_node_in_group("hud")

#  o nó tem que se chamar DoorSound (AudioStreamPlayer2D)
@onready var door_sound: AudioStreamPlayer2D = $DoorSound

# (opcional) se você tiver o som de fechar também, crie outro AudioStreamPlayer2D chamado DoorCloseSound
@onready var door_close_sound: AudioStreamPlayer2D = get_node_or_null("DoorCloseSound")

var player_inside := false
var asking := false
var entering := false

func _ready():
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node):
	if body.is_in_group("player"):
		player_inside = true
		# mostra a mensagem só uma vez ao entrar
		if not entering and not asking and hud:
			hud.show_message("Entrar no Dojo das sombras?\nPressione E")
			asking = true

func _on_body_exited(body: Node):
	if body.is_in_group("player"):
		player_inside = false
		asking = false
		entering = false
		if hud:
			hud.hide_message()

func _process(_delta):
	# confirma entrada
	if player_inside and not entering and Input.is_action_just_pressed("interact"):
		entering = true

		if hud:
			hud.hide_message()

		if is_instance_valid(door_sound):
			door_sound.play()

		# tempo pro som e “sensação de abrir”
		await get_tree().create_timer(0.35).timeout

		# (opcional) som de fechar logo antes de trocar
		if is_instance_valid(door_close_sound):
			door_close_sound.play()
			await get_tree().create_timer(0.15).timeout

		get_tree().change_scene_to_file("res://scenes/dojo_fase2.tscn")
