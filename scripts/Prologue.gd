extends Control

# Referências atualizadas para o seu novo nó de vídeo
@onready var video_player = $VideoStreamPlayer 
@onready var text = $VBox/Text
@onready var narration = $Narration
@onready var btn_skip = $CanvasLayer/BtnSkip

@export var next_scene_path := "res://scenes/Dojo01.tscn"

var lines := [
	"O sol da manhã iluminava a Vila do Samurai.\nEntre montanhas e bambus, o som das espadas ecoava como música da disciplina.",
	"Hengon treinava desde o nascer do dia.\nSeus golpes firmes refletiam o sonho de se tornar o maior espadachim do Japão feudal.",
	"Mas o destino não respeita a paz dos inocentes.\nO céu escureceu.\nLâminas inimigas cortaram o silêncio.",
	"A vila ardia.\nGritos, fogo e sangue misturavam-se ao vento.\nMestre Kaede caiu diante dos invasores.",
	"\"As sombras se espalham pelo Japão...\"\n— murmurou o mestre.\n\"Busque o poder... mas cuidado com o preço.\"",
	"Naquela noite, Hengon partiu.\nDeixando para trás sua inocência.\nNascia ali o Executor de Demônios."
]

var skipped := false

func _ready():
	# Conectar o botão de pular
	btn_skip.pressed.connect(_on_skip_pressed)

	# Verificação de segurança
	if not narration or not narration.stream:
		push_error("Narração não encontrada!")
		return
	
	if not video_player:
		push_error("VideoStreamPlayer não encontrado na árvore de nós!")
		return

	# Configurações iniciais do vídeo
	video_player.expand = true # Garante que ele possa crescer
	video_player.loop = true   # Mantém a batalha rodando enquanto durar o texto
	
	# Cálculo de tempo
	var total_time = narration.stream.get_length()
	var time_per_line = total_time / lines.size()

	# Inicia o vídeo e o som juntos
	video_player.play()
	narration.play()

	text.modulate.a = 0
	await _play_lines(time_per_line)

	if not skipped:
		# Aguarda o áudio terminar caso o texto acabe antes
		if narration.playing:
			await narration.finished
		_go_next_scene()

# ================================
# EXIBIR TEXTO (Loop das falas)
# ================================
func _play_lines(time_per_line):
	for line in lines:
		if skipped:
			break

		text.text = line
		
		# Fade In do texto
		var fade = create_tween()
		fade.tween_property(text, "modulate:a", 1.0, 1.0)
		
		# Espera o tempo da linha (descontando o tempo do fade)
		await get_tree().create_timer(time_per_line).timeout
		
		# Fade Out para a próxima linha entrar limpa
		var fade_out = create_tween()
		fade_out.tween_property(text, "modulate:a", 0.0, 0.5)
		await fade_out.finished

# ================================
# FUNÇÕES DE CONTROLE
# ================================
func _on_skip_pressed():
	if skipped:
		return
	_go_next_scene()

func _go_next_scene():
	if skipped: return
	skipped = true
	
	if narration:
		narration.stop()
	
	# Removido o acesso à propriedade .playing que causava o erro
	video_player.stop() 
	
	get_tree().change_scene_to_file(next_scene_path)
