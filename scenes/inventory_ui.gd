extends Control

@onready var btn_normal: TextureButton = $Panel/GridContainer/BtnNormal
@onready var btn_fire: TextureButton = $Panel/GridContainer/BtnFire
@onready var panel: Panel = $Panel

var player: Node = null


func _ready():
	visible = true # começa 

	btn_normal.pressed.connect(_equip_normal)
	btn_fire.pressed.connect(_equip_fire)

	_update_buttons()


# =================================================
# RECEBE REFERÊNCIA DO PLAYER
# =================================================

func set_player(p):
	player = p


# =================================================
# ABRIR / FECHAR INVENTÁRIO
# =================================================

func toggle():
	visible = !visible
	
	if visible:
		_update_buttons()


# =================================================
# EQUIPAR ESPADA NORMAL
# =================================================

func _equip_normal():
	print("clicou espada normal")

	GameState.equipped_weapon = "normal"
	_apply_to_player()
	_update_buttons()
	toggle()


# =================================================
# EQUIPAR ESPADA DE FOGO
# =================================================

func _equip_fire():

	# Verifica se está desbloqueada
	if not GameState.has_fire_sword:
		print("Espada de fogo ainda não desbloqueada!")
		return

	print("clicou espada fogo")

	GameState.equipped_weapon = "fire"
	_apply_to_player()
	_update_buttons()
	toggle()


# =================================================
# APLICAR VISUAL NO PLAYER
# =================================================

func _apply_to_player():

	if player == null:
		print("ERRO: Player não foi setado no inventário!")
		return

	if player.has_method("apply_skin"):
		print("Aplicando skin:", GameState.equipped_weapon)
		player.apply_skin()
	else:
		print("Player não possui método apply_skin()")


# =================================================
# ATUALIZA VISUAL DOS BOTÕES
# =================================================

func _update_buttons():

	# Desativa botão da espada de fogo se ainda não tem
	btn_fire.disabled = not GameState.has_fire_sword

	# Reset visual
	btn_normal.modulate = Color(1,1,1,1)
	btn_fire.modulate = Color(1,1,1,1)

	# Destaca espada equipada
	if GameState.equipped_weapon == "normal":
		btn_normal.modulate = Color(0.475, 0.906, 1.0, 1.0) # azul suave

	elif GameState.equipped_weapon == "fire":
		btn_fire.modulate = Color(0.834, 0.217, 0.065, 1.0) # vermelho suave
