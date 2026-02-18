extends CanvasLayer

@onready var player_bar: TextureProgressBar = $UIRoot/Margin/Top/HPBar
@onready var enemy_bar: TextureProgressBar = $UIRoot/Margin/Top/EnemyBar
@onready var stamina_bar: TextureProgressBar = $UIRoot/Margin/Top/StaminaBar
@onready var msg: Label = $UIRoot/Center/Message

@onready var player_name: Label = $UIRoot/Margin/Top/HPBar/PlayerName
@onready var enemy_name: Label = $UIRoot/Margin/Top/EnemyBar/EnemyName


func _ready():
	add_to_group("hud")

	# Nome fixo do player
	player_name.text = "HEGON"

	# Inimigo começa escondido
	enemy_bar.visible = false
	enemy_name.visible = false


# =========================
# PLAYER
# =========================
func set_player_hp(value:int, max_value:int):
	player_bar.max_value = max_value
	player_bar.value = clamp(value, 0, max_value)


# =========================
# INIMIGO
# =========================
func set_enemy_hp(value:int, max_value:int):
	enemy_bar.max_value = max_value
	enemy_bar.value = clamp(value, 0, max_value)

	var is_alive = value > 0
	enemy_bar.visible = is_alive
	enemy_name.visible = is_alive


func set_enemy_name(name:String):
	enemy_name.text = name


# =========================
# STAMINA
# =========================
func set_stamina(value:float, max_value:float):
	stamina_bar.max_value = max_value
	stamina_bar.value = clamp(value, 0, max_value)


# =========================
# MENSAGENS
# =========================
func show_message(text:String):
	msg.text = text
	msg.visible = true


func hide_message():
	msg.visible = false
