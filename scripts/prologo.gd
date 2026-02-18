extends Control

@onready var label = $Label
@onready var bg = $TextureRect
@onready var music = $AudioStreamPlayer

var story_parts = [
"O sol da manhã iluminava a Vila do Samurai.\nEntre montanhas e bambus, o som das espadas ecoava como música da disciplina.",

"Hengon treinava desde o nascer do dia.\nSeus golpes firmes refletiam o sonho de se tornar o maior espadachim do Japão feudal.",

"Mas o destino não respeita a paz dos inocentes.\nO céu escureceu.\nLâminas inimigas cortaram o silêncio.",

"A vila ardia.\nGritos, fogo e sangue misturavam-se ao vento.\nMestre Kaede caiu diante dos invasores.",

"\"As sombras se espalham pelo Japão...\"\n— murmurou o mestre.\n\"Busque o poder... mas cuidado com o preço.\"",

"Naquela noite, Hengon partiu.\nDeixando para trás sua inocência.\nNascia ali o Executor de Demônios."
]

var current_part := 0
var typing_speed := 0.03

func _ready():
	label.text = ""
	label.modulate.a = 1
	
	if music:
		music.play()
	
	show_next_part()

func show_next_part():
	if current_part >= story_parts.size():
		await get_tree().create_timer(2.0).timeout
		get_tree().change_scene_to_file("res://scenes/Dojo01.tscn")
		return
	
	label.text = ""
	await type_text(story_parts[current_part])
	
	await get_tree().create_timer(3.0).timeout
	
	current_part += 1
	show_next_part()

func type_text(text):
	for i in text.length():
		label.text += text[i]
		await get_tree().create_timer(typing_speed).timeout

func _input(event):
	if event.is_action_pressed("ui_accept"):
		get_tree().change_scene_to_file("res://scenes/Dojo01.tscn")
