extends CharacterBody2D

signal died

# =====================================
# CONFIGURAÇÕES
# =====================================
@export_group("Atributos")
@export var speed := 170.0
@export var max_hp := 3
@export var gravity := 1600.0

@export_group("Combate")
@export var attack_range := 70.0
@export var attack_damage := 1
@export var attack_cooldown := 1.2
@export var min_distance := 40.0 # Evita ficar em cima do player
@export var knockback_force := 300.0 # Força do empurrão ao tomar dano


# =====================================
# ESTADOS
# =====================================
enum State { IDLE, CHASE, ATTACK, HURT, DEAD }
var current_state = State.IDLE

# =====================================
# VARIÁVEIS INTERNAS
# =====================================
var hp : int
var player : Node2D
var can_attack := true # Controla apenas o tempo de recarga

# Referências
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var blood = $BloodEffect
@onready var col: CollisionShape2D = $CollisionShape2D
@onready var hud = get_tree().get_first_node_in_group("hud")

# =====================================
# INICIALIZAÇÃO
# =====================================
func _ready():
	hp = max_hp
	add_to_group("enemy")
	
	# Espera um frame para garantir que o player carregou
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	
	if hud:
		hud.set_enemy_hp(hp, max_hp)

# =====================================
# LOOP DE FÍSICA
# =====================================
func _physics_process(delta):
	# Aplica gravidade em todos os estados (exceto se quiser que corpo flutue morto)
	if not is_on_floor():
		velocity.y += gravity * delta

	match current_state:
		State.IDLE:
			_state_idle_logic()
		State.CHASE:
			_state_chase_logic()
		State.ATTACK:
			_state_attack_logic()
		State.HURT:
			_state_hurt_logic()
		State.DEAD:
			pass # Não faz nada, só cai (gravidade)

	move_and_slide()
	_update_animation()

# =====================================
# LÓGICA DOS ESTADOS
# =====================================

func _state_idle_logic():
	velocity.x = move_toward(velocity.x, 0, speed * 0.1) # Desaceleração suave
	if _check_player_detection():
		current_state = State.CHASE

func _state_chase_logic():
	if not is_instance_valid(player):
		current_state = State.IDLE
		return

	var dx = player.global_position.x - global_position.x
	var distance = abs(dx)
	
	# Vira o sprite
	sprite.flip_h = dx < 0

	# Decisão de movimento
	if distance < min_distance:
		# Muito perto? Recua um pouco
		velocity.x = -sign(dx) * (speed * 0.5)
	elif distance > attack_range:
		# Longe? Persegue
		velocity.x = sign(dx) * speed
	else:
		# Na distância certa? Para e tenta atacar
		velocity.x = 0
		if can_attack:
			_start_attack()

func _state_attack_logic():
	# Durante o ataque, ele fica parado (ou com um leve deslize se quiser)
	velocity.x = move_toward(velocity.x, 0, 20.0)

func _state_hurt_logic():
	# Durante o dano, ele perde o controle e sofre atrito
	velocity.x = move_toward(velocity.x, 0, 10.0)

# =====================================
# SISTEMA DE ATAQUE
# =====================================
func _start_attack():
	current_state = State.ATTACK
	can_attack = false
	
	# Momento exato do dano (sincronizado com animação)
	# DICA: O ideal é usar "Call Method Track" no AnimationPlayer, 
	# mas aqui usamos timer para manter seu estilo.
	var damage_delay_timer = get_tree().create_timer(0.25)
	await damage_delay_timer.timeout
	
	# Verifica se ainda estamos atacando e vivos antes de dar dano
	if current_state == State.ATTACK and is_instance_valid(player):
		var dist = global_position.distance_to(player.global_position)
		# Margem de erro pequena para o ataque não falhar se o player mover 1 pixel
		if dist <= attack_range + 10.0: 
			if player.has_method("take_damage"):
				# Calcula direção do empurrão no player
				var dir = sign(player.global_position.x - global_position.x)
				if dir == 0: dir = 1 # Evita 0
				player.take_damage(attack_damage, dir)
	
	# Espera animação terminar para voltar a perseguir
	# Assumindo que a animação tem ~0.5 a 0.8s. Ajuste este tempo ou use sinal animation_finished
	await get_tree().create_timer(0.3).timeout 
	
	if current_state == State.ATTACK:
		current_state = State.CHASE
		
	# Inicia cooldown separado
	await get_tree().create_timer(attack_cooldown).timeout
	can_attack = true

# =====================================
# SISTEMA DE DANO E MORTE
# =====================================
func take_damage(amount: int, from_dir: int):
	if current_state == State.DEAD:
		return

	# Reduz HP
	hp -= amount
	hp = max(hp, 0)
	
	if hud:
		hud.set_enemy_hp(hp, max_hp)

	if hp <= 0:
		_die()
	else:
		# Entra no estado de HURT (Dano)
		current_state = State.HURT
		# Aplica o Knockback
		velocity.x = from_dir * knockback_force
		velocity.y = -150 # Pulinho leve para "destravar" do chão
		
		# Pisca o sprite (efeito visual)
		sprite.modulate = Color(10, 10, 10, 1) # Flash branco
		var tween = create_tween()
		tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
		
		# Tempo travado no estado de dor (stun)
		await get_tree().create_timer(0.3).timeout
		
		# Se ainda estiver vivo, volta a perseguir
		if current_state == State.HURT:
			current_state = State.CHASE

func _die():
	current_state = State.DEAD
	velocity = Vector2.ZERO
	
	if col:
		col.set_deferred("disabled", true) # Use set_deferred para evitar erro de física
	
	if hud:
		hud.set_enemy_hp(0, max_hp)

	# Efeitos
	if blood:
		blood.global_position = global_position
		blood.restart()
		blood.emitting = true

	# Slow motion
	Engine.time_scale = 0.4
	await get_tree().create_timer(0.15).timeout # Tempo real reduzido
	Engine.time_scale = 1.0

	died.emit()
	
	# Animação de morte se tiver, senão fade out
	if sprite.sprite_frames.has_animation("death"):
		sprite.play("death")
		await sprite.animation_finished
	else:
		var tween = create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, 0.5)
		await tween.finished

	queue_free()

# =====================================
# GERENCIADOR DE ANIMAÇÃO
# =====================================
func _update_animation():
	var anim_name = "ronin_idle_1"
	
	match current_state:
		State.IDLE:
			anim_name = "ronin_idle_1"
		State.CHASE:
			anim_name = "ronin_run_1"
		State.ATTACK:
			anim_name = "ronin_atk_1"
		State.HURT:
			# Se tiver animação de hit, coloque aqui. Se não, usa idle ou run
			if sprite.sprite_frames.has_animation("ronin_hit"):
				anim_name = "ronin_hit"
			else:
				anim_name = "ronin_idle_1"
		State.DEAD:
			if sprite.sprite_frames.has_animation("death"):
				anim_name = "death"

	# Só troca se for diferente para não reiniciar o frame
	if sprite.animation != anim_name:
		sprite.play(anim_name)

# =====================================
# UTILITÁRIOS
# =====================================
func _check_player_detection() -> bool:
	if not is_instance_valid(player):
		return false
	# Distância simples para começar a perseguir (ex: 300px)
	return global_position.distance_to(player.global_position) < 400.0
