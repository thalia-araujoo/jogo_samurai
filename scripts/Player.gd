extends CharacterBody2D

signal hp_changed(current, max_val)

# =================================================
# CONFIGURAÇÕES
# =================================================
@export_group("Movimento")
@export var speed := 320.0
@export var jump_velocity := -620.0
@export var gravity := 1800.0
@export var coyote_time := 0.1 # Tempo extra para pular ao cair
@export var jump_buffer_time := 0.1 # Tempo para memorizar o pulo antes de tocar o chão

@export_group("Combate")
@export var max_hp := 10
@export var attack_range := 80.0
@export var attack_height_limit := 50.0 # Diferença de altura máxima para acertar
@export var attack_cooldown := 0.4
@export var invincibility_time := 1.0
@export var knockback_resistance := 0.5 # 0 = voa longe, 1 = nem mexe

@export_group("Visuais")
@export var normal_skin: SpriteFrames
@export var fire_skin: SpriteFrames
@export var cam_shake_strength := 5.0
@export var cam_shake_fade := 10.0

# =================================================
# ESTADOS E VARIÁVEIS
# =================================================
enum State { IDLE, RUN, JUMP, FALL, ATTACK, HURT, DEAD }
var current_state = State.IDLE

var hp : int
var facing := 1 # 1 = Direita, -1 = Esquerda
var base_damage := 1
var can_attack := true
var coyote_timer := 0.0
var jump_buffer_timer := 0.0
var shake_strength_current := 0.0

# Referências
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var sword_sound: AudioStreamPlayer2D = $SwordSound
@onready var hurt_sound: AudioStreamPlayer2D = $HurtSound
@onready var game_over_sfx = get_tree().get_first_node_in_group("gameover_sound")
@onready var camera: Camera2D = $Camera2D
@onready var hud = get_tree().get_first_node_in_group("hud")

var inventory_ui: Node = null

# =================================================
# INICIALIZAÇÃO
# =================================================
func _ready():
	hp = max_hp
	add_to_group("player")
	
	# Busca UI de forma segura
	inventory_ui = get_tree().current_scene.get_node_or_null("CanvasLayer/InventoryUI")
	if inventory_ui and inventory_ui.has_method("set_player"):
		inventory_ui.set_player(self)

	apply_skin()

	if hud and hud.has_method("set_player_hp"):
		hud.set_player_hp(hp, max_hp)

# =================================================
# LOOP DE FÍSICA (MAIN LOOP)
# =================================================
func _physics_process(delta):
	
	# Inputs globais (Inventário)
	if Input.is_action_just_pressed("inventory") and inventory_ui:
		inventory_ui.toggle()
		# Se o inventário pausar o jogo, o return é automático pelo pause_mode. 
		# Se não pausar, adicione lógica aqui para travar o player.

	# Máquina de Estados
	match current_state:
		State.IDLE:
			_state_ground_logic(delta)
			_apply_friction(delta)
		State.RUN:
			_state_ground_logic(delta)
			_apply_movement(delta)
		State.JUMP:
			_state_air_logic(delta)
			_apply_movement(delta)
		State.FALL:
			_state_air_logic(delta)
			_apply_movement(delta)
		State.ATTACK:
			_state_attack_logic(delta)
		State.HURT:
			_state_hurt_logic(delta)
		State.DEAD:
			_state_dead_logic(delta)

	_apply_gravity(delta)
	move_and_slide()
	_update_camera_shake(delta)
	_update_animation()
	
	# Atualiza timers auxiliares
	if coyote_timer > 0: coyote_timer -= delta
	if jump_buffer_timer > 0: jump_buffer_timer -= delta
	
	# Limites do mapa (Opcional - Remova se seu mapa for grande!)
	# global_position.x = clamp(global_position.x, 0, 1920) 

# =================================================
# LÓGICA DE ESTADOS
# =================================================

func _state_ground_logic(_delta):
	# Transições
	if not is_on_floor():
		current_state = State.FALL
		coyote_timer = coyote_time # Ativa Coyote Time
		return

	if Input.is_action_just_pressed("jump") or jump_buffer_timer > 0:
		_jump()
		return

	if Input.is_action_just_pressed("attack") and can_attack:
		_start_attack()
		return

	# Movimento
	var dir = Input.get_axis("move_left", "move_right")
	if dir != 0:
		current_state = State.RUN
		facing = sign(dir)
	else:
		current_state = State.IDLE

func _state_air_logic(_delta):
	# Buffer de pulo (permite apertar pulo antes de cair)
	if Input.is_action_just_pressed("jump"):
		jump_buffer_timer = jump_buffer_time
		
		# Coyote Jump (Pulo no ar logo após cair)
		if coyote_timer > 0:
			_jump()

	# Aterrisagem
	if is_on_floor():
		current_state = State.IDLE
		
	# Ataque aéreo (Opcional - se quiser atacar pulando, mude aqui)
	# if Input.is_action_just_pressed("attack"): ...

func _state_attack_logic(delta):
	velocity.x = move_toward(velocity.x, 0, speed * 2 * delta) # Freia rápido

func _state_hurt_logic(delta):
	# Atrito no ar ou chão enquanto machucado
	velocity.x = move_toward(velocity.x, 0, speed * delta)
	
func _state_dead_logic(_delta):
	velocity.x = 0

# =================================================
# MOVIMENTAÇÃO E FÍSICA
# =================================================
func _apply_gravity(delta):
	if not is_on_floor():
		velocity.y += gravity * delta

func _apply_movement(_delta):
	var dir = Input.get_axis("move_left", "move_right")
	if dir:
		velocity.x = dir * speed
		facing = dir

func _apply_friction(_delta):
	velocity.x = move_toward(velocity.x, 0, speed)

func _jump():
	velocity.y = jump_velocity
	current_state = State.JUMP
	coyote_timer = 0 # Consome o coyote
	jump_buffer_timer = 0 # Consome o buffer

# =================================================
# COMBATE
# =================================================
func _start_attack():
	current_state = State.ATTACK
	can_attack = false
	
	if sword_sound:
		sword_sound.play()
	
	# Toca animação imediatamente (para responsividade)
	sprite.play("hengon_atk_1")
	
	# Delay para o momento do impacto (ajuste conforme o frame da animação)
	await get_tree().create_timer(0.15).timeout 
	
	if current_state == State.ATTACK: # Checa se ainda está atacando (não tomou dano)
		_check_hitbox()
		# Impulso para frente (game feel)
		shake_camera(2.0)
	
	# Espera animação terminar (assumindo ~0.4s total)
	await get_tree().create_timer(0.25).timeout
	
	if current_state == State.ATTACK:
		current_state = State.IDLE
	
	# Cooldown real
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

func _check_hitbox():
	# Melhoria: Checa apenas inimigos na direção correta e distância correta
	var enemies = get_tree().get_nodes_in_group("enemy")
	var hit_anyone = false
	
	for e in enemies:
		if not is_instance_valid(e) or e == self:
			continue
			
		# Verifica distância horizontal
		var dx = e.global_position.x - global_position.x
		# Verifica distância vertical (para não bater em quem está muito acima/abaixo)
		var dy = abs(e.global_position.y - global_position.y)
		
		# Lógica: Inimigo está na direção que estou olhando? Está perto? Altura bate?
		if sign(dx) == facing or (abs(dx) < 10): # < 10 permite acertar se estiver muito colado
			if abs(dx) <= attack_range and dy <= attack_height_limit:
				if e.has_method("take_damage"):
					e.take_damage(_get_damage(), facing)
					hit_anyone = true
	
	if hit_anyone:
		shake_camera(6.0)

func _get_damage() -> int:
	# Assume que GameState existe. Se der erro, verifique seu Autoload.
	if GameState.get("equipped_weapon") == "fire":
		return base_damage + 1
	return base_damage

# =================================================
# DANO E MORTE
# =================================================
func take_damage(amount: int, from_dir: int = 0):
	if current_state == State.DEAD or current_state == State.HURT:
		return
		
	hp -= amount
	hp = clamp(hp, 0, max_hp)
	
	if hud:
		hud.set_player_hp(hp, max_hp) # Se o sinal não funcionar, chamada direta
	
	emit_signal("hp_changed", hp, max_hp)
	
	if hp <= 0:
		_die()
	else:
		_get_hurt(from_dir)

func _get_hurt(from_dir: int):
	current_state = State.HURT
	if hurt_sound: hurt_sound.play()
	
	# Knockback
	velocity.y = -200
	velocity.x = from_dir * 250 # Empurrão
	
	shake_camera(8.0)
	_flash_sprite()
	
	# Tempo travado no hit
	await get_tree().create_timer(0.3).timeout
	
	if current_state == State.HURT:
		current_state = State.IDLE
		# Pequena invencibilidade pós-hit
		var temp_layer = collision_layer
		set_collision_layer_value(1, false) # Desliga colisão com inimigo (exemplo)
		await get_tree().create_timer(invincibility_time).timeout
		set_collision_layer_value(1, true)

func _die():
	current_state = State.DEAD
	if game_over_sfx: game_over_sfx.play()
	
	shake_camera(10.0)
	
	# Efeito visual de morte
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", Color.RED, 0.2)
	tween.tween_property(sprite, "modulate:a", 0.0, 1.5)
	
	Engine.time_scale = 0.3
	await get_tree().create_timer(1.0).timeout # Tempo em slow motion
	Engine.time_scale = 1.0
	
	GameState.last_scene_path = get_tree().current_scene.scene_file_path
	get_tree().change_scene_to_file("res://scenes/Ending.tscn")

# =================================================
# VISUAIS E UTILITÁRIOS
# =================================================
func apply_skin():
	if GameState.get("equipped_weapon") == "fire" and fire_skin:
		sprite.sprite_frames = fire_skin
	elif normal_skin:
		sprite.sprite_frames = normal_skin
	
	sprite.stop()


func _update_animation():
	var anim = "hengon_idle_1"
	
	match current_state:
		State.IDLE: anim = "hengon_idle_1"
		State.RUN:  anim = "hengon_run_1"
		State.JUMP: anim = "hengon_jump" if sprite.sprite_frames.has_animation("hengon_jump") else "hengon_run_1"
		State.FALL: anim = "hengon_fall" if sprite.sprite_frames.has_animation("hengon_fall") else "hengon_idle_1"
		State.ATTACK: anim = "hengon_atk_1"
		State.HURT: anim = "hengon_hit" if sprite.sprite_frames.has_animation("hengon_hit") else "hengon_idle_1"
	
	if sprite.animation != anim:
		sprite.play(anim)
	
	# Flip Horizontal
	if current_state != State.ATTACK and current_state != State.HURT and current_state != State.DEAD:
		sprite.flip_h = (facing == -1)

func shake_camera(amount: float):
	shake_strength_current = amount

func _update_camera_shake(delta):
	if shake_strength_current > 0:
		shake_strength_current = lerp(shake_strength_current, 0.0, cam_shake_fade * delta)
		camera.offset = Vector2(
			randf_range(-shake_strength_current, shake_strength_current),
			randf_range(-shake_strength_current, shake_strength_current)
		)

func _flash_sprite():
	# Pisca o sprite para indicar dano
	for i in range(4):
		sprite.visible = false
		await get_tree().create_timer(0.05).timeout
		sprite.visible = true
		await get_tree().create_timer(0.05).timeout
