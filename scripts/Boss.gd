extends CharacterBody2D

signal died
signal hp_changed(current, max)

# =========================
# CONFIGURAÇÕES
# =========================
@export_group("Atributos")
@export var speed: float = 140.0 # Um pouco mais lento pra ser justo
@export var dash_speed: float = 600.0
@export var max_hp: int = 12
@export var gravity: float = 1600.0
@export var min_distance: float = 40.0

@export_group("Combate")
@export var melee_range: float = 60.0 # Reduzi o alcance (era 70)
@export var attack_damage: int = 1 
@export var damage_cooldown: float = 1.0

@export_group("Visual")
@export var sprite_original_olha_direita := true

# =========================
# VARIÁVEIS INTERNAS
# =========================
var hp: int
var player: Node2D
var phase := 1
var invuln := 0.0
var hitstun := 0.0
var dash_timer := 3.0 # Dash menos frequente
var dead := false
var attacking := false
var intro_locked := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hud = get_tree().get_first_node_in_group("hud")
@onready var col: CollisionShape2D = $CollisionShape2D

# =========================
# INICIALIZAÇÃO
# =========================
func _ready():
	hp = max_hp
	add_to_group("enemy")
	
	# Garante collision layer correta (Inimigo)
	set_collision_layer_value(2, true)

	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")

	_play("IDLE")
	
	if hud and hud.has_method("set_enemy_hp"):
		hp_changed.connect(hud.set_enemy_hp)
	
	emit_signal("hp_changed", hp, max_hp)

# =========================
# CONTROLE
# =========================
func lock_intro():
	intro_locked = true
	velocity = Vector2.ZERO
	attacking = false
	_play("IDLE")

func unlock_intro():
	intro_locked = false

# =========================
# FÍSICA
# =========================
func _physics_process(delta):
	if dead: return

	if not is_on_floor():
		velocity.y += gravity * delta

	if intro_locked:
		move_and_slide()
		return

	if not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
		return

	# Timers
	if invuln > 0: invuln -= delta
	if dash_timer > 0: dash_timer -= delta

	if hitstun > 0:
		hitstun -= delta
		velocity.x = move_toward(velocity.x, 0, 1000 * delta)
	else:
		_update_ai(delta)

	move_and_slide()

# =========================
# INTELIGÊNCIA ARTIFICIAL
# =========================
func _update_ai(_delta):
	if attacking: return

	var dx = player.global_position.x - global_position.x
	var distance = abs(dx)
	var dir = sign(dx)
	if dir == 0: dir = 1

	# Vira o Sprite
	if dx < 0:
		sprite.flip_h = sprite_original_olha_direita
	else:
		sprite.flip_h = not sprite_original_olha_direita

	# Se estiver muito perto, recua (pra não bugar colisão)
	if distance < min_distance:
		velocity.x = -dir * (speed * 0.5)
		_play("RUN")
		return

	# Decide Ataque
	if distance <= melee_range:
		_start_melee()
		return

	# Dash (Só se estiver longe e com timer zerado)
	if dash_timer <= 0 and distance > 150 and distance < 400:
		_start_dash(dir)
		return

	# Persegue
	velocity.x = dir * speed
	_play("RUN")

# =========================
# ATAQUE NORMAL (CORRIGIDO)
# =========================
func _start_melee():
	attacking = true
	velocity.x = 0
	_play("ATTACK1")

	# Espera o momento do "HIT" na animação (ajuste esse tempo se precisar)
	await get_tree().create_timer(0.4).timeout 
	if dead: return

	# --- VERIFICAÇÃO DE HITBOX MAIS RIGOROSA ---
	if is_instance_valid(player):
		var dist_x = abs(player.global_position.x - global_position.x)
		var dist_y = abs(player.global_position.y - global_position.y)
		
		# Só acerta se:
		# 1. Player estiver perto horizontalmente (range + margem pequena)
		# 2. Player estiver na mesma altura (não pulou por cima)
		# 3. Boss estiver olhando para o lado certo
		var boss_olhando_esquerda = sprite.flip_h == sprite_original_olha_direita
		var player_na_esquerda = (player.global_position.x < global_position.x)
		
		var acertou_lado = (boss_olhando_esquerda == player_na_esquerda)
		
		if dist_x <= melee_range + 10 and dist_y < 60 and acertou_lado:
			if player.has_method("take_damage"):
				var dir_empr = sign(player.global_position.x - global_position.x)
				if dir_empr == 0: dir_empr = 1
				player.take_damage(attack_damage, dir_empr)

	await get_tree().create_timer(0.5).timeout
	attacking = false

# =========================
# DASH (CORRIGIDO)
# =========================
func _start_dash(dir):
	attacking = true
	dash_timer = 4.0 if phase == 1 else 2.5 # Dash mais raro

	_play("ATTACK1")
	
	velocity.y = -150 # Pulo menor
	velocity.x = dir * dash_speed

	await get_tree().create_timer(0.3).timeout
	if dead: return
	
	# Verifica colisão durante o dash
	if is_instance_valid(player):
		var dist = global_position.distance_to(player.global_position)
		# Hitbox um pouco maior no dash, mas ainda checa distância
		if dist < 80: 
			if player.has_method("take_damage"):
				player.take_damage(attack_damage, dir) # Dano normal (1)

	await get_tree().create_timer(0.3).timeout
	velocity.x = 0
	attacking = false

# =========================
# TOMAR DANO
# =========================
func take_damage(amount: int, from_dir: int = 1):
	if dead or invuln > 0: return

	hp -= amount
	hp = clamp(hp, 0, max_hp)

	invuln = 0.5 # Mais tempo invulnerável pra não ser "spammado"
	hitstun = 0.2
	velocity.x = from_dir * 300
	velocity.y = -100

	_play("HURT")
	emit_signal("hp_changed", hp, max_hp)

	# FASE 2
	if hp <= max_hp * 0.5 and phase == 1:
		phase = 2
		speed *= 1.2
		dash_speed *= 1.1
		sprite.modulate = Color(1, 0.4, 0.4) # Vermelho escuro

	if hp <= 0:
		_die()

# =========================
# MORTE
# =========================
func _die():
	if dead: return
	dead = true
	attacking = false
	hp = 0
	velocity = Vector2.ZERO
	
	set_physics_process(false)
	if col: col.set_deferred("disabled", true)

	emit_signal("hp_changed", 0, max_hp)
	_play("DEATH")
	died.emit()
	
	await get_tree().create_timer(2.0).timeout
	queue_free()

func _play(anim: String):
	if sprite and sprite.sprite_frames and sprite.sprite_frames.has_animation(anim):
		if sprite.animation != anim:
			sprite.play(anim)
