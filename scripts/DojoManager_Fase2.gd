extends Node

@export var enemy_scene: PackedScene
@export var boss_scene: PackedScene

@onready var player_spawn = $"../PlayerSpawn"
@onready var enemy_spawn = $"../EnemySpawn"
@onready var boss_spawn = $"../BossSpawn"
@onready var world_music = $"../WorldMusic"
@onready var boss_music = $"../BossMusic"
@onready var victory_sfx = $"../VictorySound"
@onready var skip_btn = $"../CanvasLayer/SkipDialog"

var skip_dialog := false
var current_bubble = null

var wave := 0
var current_enemy = null
var boss_spawned := false
var player = null


# =========================
# READY
# =========================
func _ready():

	if skip_btn:
		skip_btn.pressed.connect(_on_skip_pressed)
		skip_btn.visible = false

	call_deferred("_start")


# =========================
# SKIP
# =========================
func _on_skip_pressed():
	skip_dialog = true

	if current_bubble:
		current_bubble.queue_free()
		current_bubble = null

	_finish_intro()



# =========================
# START
# =========================
func _start():
	_spawn_player()
	start_next_wave()


# =========================
# SPAWN PLAYER
# =========================
func _spawn_player():
	var player_scene = load("res://scenes/Player.tscn")
	player = player_scene.instantiate()
	player.global_position = player_spawn.global_position
	get_parent().add_child(player)


# =========================
# WAVES
# =========================
func start_next_wave():

	if boss_spawned:
		return

	wave += 1

	if wave <= 2:
		spawn_enemy()
	elif wave == 3:
		await spawn_boss_intro()
	else:
		_victory()


# =========================
# ENEMY NORMAL
# =========================
func spawn_enemy():

	current_enemy = enemy_scene.instantiate()
	current_enemy.global_position = enemy_spawn.global_position
	get_parent().add_child(current_enemy)

	current_enemy.died.connect(_on_enemy_defeated)


func _on_enemy_defeated():

	Engine.time_scale = 0.4
	await get_tree().create_timer(0.6).timeout
	Engine.time_scale = 1.0

	start_next_wave()


# =========================
# INTRO DO BOSS
# =========================
func spawn_boss_intro():

	boss_spawned = true
	skip_dialog = false

	if skip_btn:
		skip_btn.visible = true

	if world_music and world_music.playing:
		world_music.stop()

	await get_tree().create_timer(1.0).timeout

	if boss_music and not boss_music.playing:
		boss_music.play()

	await get_tree().create_timer(0.3).timeout

	current_enemy = boss_scene.instantiate()
	current_enemy.global_position = boss_spawn.global_position
	get_parent().add_child(current_enemy)

	# Dica tutorial
	var tutorial = get_tree().current_scene.get_node_or_null("CanvasLayer/TutorialHint")
	if tutorial and not GameState.hint_boss:
		tutorial.show_hint("Um chefe poderoso apareceu, cuidado!")
		GameState.hint_boss = true

	if player and current_enemy.has_node("AnimatedSprite2D"):
		var dx = player.global_position.x - current_enemy.global_position.x
		current_enemy.get_node("AnimatedSprite2D").flip_h = dx < 0

	if current_enemy.has_method("lock_intro"):
		current_enemy.lock_intro()

	if player:
		player.set_physics_process(false)

	# =========================
	# DIÁLOGO 
	# =========================
	await _dialog(current_enemy, "Meus alunos caíram... A fraqueza deles foi sua sorte.")
	if skip_dialog: return _finish_intro()

	await _dialog(player, "Sorte? Minha lâmina não conhece sorte,\n apenas morte.")
	if skip_dialog: return _finish_intro()

	await _dialog(current_enemy, "Tola arrogância. Você brande essa espada como uma criança com um graveto.")
	if skip_dialog: return _finish_intro()

	await _dialog(current_enemy, "Acha que pode cortar o que não tem forma? Eu sou a própria sombra.")
	if skip_dialog: return _finish_intro()

	await _dialog(player, "Então eu serei a luz que vai extinguir você, e serei o executor de demôníos!")
	if skip_dialog: return _finish_intro()

	_finish_intro()


# =========================
# FINALIZA INTRO
# =========================
func _finish_intro():

	if player:
		player.set_physics_process(true)

	if current_enemy and current_enemy.has_method("unlock_intro"):
		current_enemy.unlock_intro()

	if skip_btn:
		skip_btn.visible = false

	if current_enemy:
		current_enemy.died.connect(_on_boss_defeated)



# =========================
# DIÁLOGO
# =========================
func _dialog(target, text):

	if skip_dialog:
		return

	var bubble_scene: PackedScene = preload("res://scenes/speech_bubble.tscn")
	current_bubble = bubble_scene.instantiate()

	get_parent().add_child(current_bubble)

	var screen_pos = target.get_global_transform_with_canvas().origin
	current_bubble.global_position = screen_pos + Vector2(-100, -140)

	await current_bubble.show_text(text)

	if skip_dialog:
		return

	await get_tree().create_timer(1.0).timeout

	if current_bubble:
		current_bubble.queue_free()
		current_bubble = null



# =========================
# MORTE DO BOSS (CINEMÁTICO)
# =========================
func _on_boss_defeated():

	# Slow motion dramático
	Engine.time_scale = 0.4
	await get_tree().create_timer(0.6).timeout
	Engine.time_scale = 1.0

	# Para música do boss
	if boss_music and boss_music.playing:
		boss_music.stop()

	# =========================
	# VITÓRIA (SOM + OVERLAY)
	# =========================
	var victory_overlay = get_tree().current_scene.get_node_or_null("CanvasLayer/VictoryOverlay")

	if victory_overlay:
		victory_overlay.visible = true

		# Reset visual antes de animar
		victory_overlay.modulate.a = 1.0
		
		var texture_rect = victory_overlay.get_node_or_null("TextureRect")
		if texture_rect:
			texture_rect.scale = Vector2(0.5, 0.5)

		var anim: AnimationPlayer = victory_overlay.get_node_or_null("AnimationPlayer")
		if anim:
			anim.stop()
			anim.play("show")

	# Toca som ao mesmo tempo
	if victory_sfx:
		victory_sfx.stop()
		victory_sfx.play()

	# Espera o jogador apreciar
	await get_tree().create_timer(3.8).timeout

	# Vai para tela final
	get_tree().change_scene_to_file("res://scenes/Victory.tscn")



# =========================
# FALLBACK
# =========================
func _victory():
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/Victory.tscn")
