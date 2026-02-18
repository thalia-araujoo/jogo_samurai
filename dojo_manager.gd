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
		return


# =========================
# ENEMY NORMAL (CORRIGIDO)
# =========================
func spawn_enemy():

	current_enemy = enemy_scene.instantiate()
	current_enemy.global_position = enemy_spawn.global_position
	
	# Adiciona ao grupo explicitamente
	if not current_enemy.is_in_group("enemy"):
		current_enemy.add_to_group("enemy")
		
	get_parent().add_child(current_enemy)

	#  AJUSTA A DIREÇÃO IMEDIATAMENTE AO NASCER
	_adjust_facing(current_enemy)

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
	
	if not current_enemy.is_in_group("enemy"):
		current_enemy.add_to_group("enemy")
		
	get_parent().add_child(current_enemy)

	# Dica Tutorial
	var tutorial = get_tree().current_scene.get_node_or_null("CanvasLayer/TutorialHint")
	if tutorial and not GameState.hint_boss:
		tutorial.show_hint("Um chefe poderoso apareceu, cuidado!")
		GameState.hint_boss = true

	# 🔥 AJUSTA O LADO QUE O BOSS OLHA
	_adjust_facing(current_enemy)

	if current_enemy.has_method("lock_intro"):
		current_enemy.lock_intro()

	if player:
		player.set_physics_process(false)

	# =========================
	# DIÁLOGO 
	# =========================
	await _dialog(current_enemy, "Sinto o cheiro de sangue em você.\n O sangue dos meus aprendizes.")
	if skip_dialog: return _finish_intro()

	await _dialog(player, "Prepare-se. O seu será o próximo a manchar este chão.")
	if skip_dialog: return _finish_intro()

	await _dialog(current_enemy, "Hahaha... Matar ovelhas fez você se sentir um lobo?")
	if skip_dialog: return _finish_intro()

	await _dialog(current_enemy, "Vou lhe ensinar a diferença entre um guerreiro..\n e um cadáver.")
	if skip_dialog: return _finish_intro()

	await _dialog(player, "Grave meu nome. Será a última coisa que ouvirá!")
	if skip_dialog: return _finish_intro()

	_finish_intro()


# =========================
# 🔥 FUNÇÃO NOVA: AJUSTAR DIREÇÃO
# =========================
func _adjust_facing(enemy_node):
	# Se o player não existe ou o inimigo não tem sprite, ignora
	if not is_instance_valid(player) or not enemy_node.has_node("AnimatedSprite2D"):
		return
		
	var sprite = enemy_node.get_node("AnimatedSprite2D")
	
	# Calcula a diferença: Se dx for negativo, Player está à ESQUERDA do inimigo
	var dx = player.global_position.x - enemy_node.global_position.x
	
	# LÓGICA DE FLIP:
	# Assume que seu desenho original (.png) olha para a DIREITA.
	# Se Player está na esquerda (dx < 0), flip_h = true (vira pra esquerda).
	# Se Player está na direita (dx > 0), flip_h = false (mantém direita).
	sprite.flip_h = dx < 0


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
# MORTE DO BOSS
# =========================
func _on_boss_defeated():

	GameState.current_phase = 2
	GameState.has_fire_sword = true
	GameState.equipped_weapon = "fire"

	Engine.time_scale = 0.4
	await get_tree().create_timer(0.6, false).timeout
	Engine.time_scale = 1.0

	if boss_music and boss_music.playing:
		boss_music.stop()

	var overlay = get_tree().current_scene.get_node_or_null("CanvasLayer/VictoryOverlay")

	if overlay:
		overlay.visible = true
		overlay.modulate = Color(1,1,1,1)

		var anim: AnimationPlayer = overlay.get_node_or_null("AnimationPlayer")
		if anim:
			anim.stop()
			anim.play("show")

	if victory_sfx:
		victory_sfx.stop()
		victory_sfx.play()

	await get_tree().create_timer(2.8).timeout

	var tutorial = get_tree().current_scene.get_node_or_null("CanvasLayer/TutorialHint")

	if tutorial and not GameState.hint_fire_sword:
		tutorial.show_hint(
			"Você obteve a Espada de Fogo!\nPressione L para abrir o inventário."
		)
		GameState.hint_fire_sword = true
		await get_tree().create_timer(2.0).timeout

	get_tree().change_scene_to_file("res://scenes/Village_Fase2.tscn")
