extends Sprite2D

func _ready():
	# Espera um frame para garantir que o Player e a Câmera já carregaram na cena
	await get_tree().process_frame
	
	var player = get_tree().get_first_node_in_group("player")
	
	if player and player.has_node("Camera2D"):
		var camera = player.get_node("Camera2D")
		_setup_camera_limits(camera)

func _setup_camera_limits(camera: Camera2D):
	# Pega o retângulo exato que a imagem ocupa na tela (considerando escala e posição)
	var rect = get_rect()
	var transform = get_global_transform()
	
	# Calcula os 4 cantos da imagem no mundo
	var global_rect = transform * rect
	
	# Aplica esses limites na câmera do Player
	camera.limit_left = int(global_rect.position.x)
	camera.limit_top = int(global_rect.position.y)
	camera.limit_right = int(global_rect.end.x)
	camera.limit_bottom = int(global_rect.end.y)
	
	print("Câmera ajustada para o cenário: ", global_rect)
