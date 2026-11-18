extends CharacterBody2D

# --- CONSTANTES DE ANIMAÇÃO ---
@export_group("Animações e Dano")
@export var damage_blink_duration: float = 2.0
@export var anim_idle: StringName = &"idle"
@export var anim_run_up: StringName = &"run_up"
@export var anim_run_down: StringName = &"run_down"
@export var anim_run_left: StringName = &"run_left"
@export var anim_run_right: StringName = &"run_right"
@export var anim_death: StringName = &"death"

# --- CONFIGURAÇÕES.constantes ---
@export_group("Status Jogador")
# Jogador
@export var speed: float = 200.0
# Vidas
@export var max_lives: int = 3
# Escudo EPI
@export var max_epi_charges: int = 3
@export var epi_duration: float = 3.0
# Bolha de Desinformação
@export var debuff_duration: float = 8.0
@export var grace_duration: float = 2.0

# --- VARIÁVEIS DE ESTADO ---
# Bolha de desinformação
var is_debuffed: bool = false
var is_in_grace_period: bool = false
var is_in_safe_area: bool = false
var safe_area_count: int = 0

# Escudo EPI
var is_shielded: bool = false
var epi_charges: int

# Carregando qual componente
var carried_component: String = ""

# Vidas
var current_lives: int

var last_damage_frame: int = -1

# Checkpoints
var checkpoint_position: Vector2 #atual
var tent_checkpoint_position: Vector2 #inicial

var is_taking_damage: bool = false
var damage_tween: Tween = null

# Controle de Áudio Híbrido
var skip_next_shelter_audio: bool = true 
var is_waiting_shelter_audio: bool = false # Flag para janela de cancelamento de som

# --- SINAIS (Avisam a Fase que algo aconteceu) ---
# Bolha de desinformação
signal debuff_state_changed(is_active: bool)
signal grace_state_changed(is_active: bool)

# Escudo EPI
signal shield_state_changed(is_active: bool)
signal epi_charges_changed(charges_left: int)

# Vidas
signal lives_changed(lives_left: int)
signal game_over

# Inventário
signal inventory_changed(component_type: String) #coletou componente
signal component_delivered(component_type: String) #entregou componente
signal component_dropped(component_type: String, drop_position: Vector2) #dropou componente

# --- REFERÊNCIAS AOS NÓS DA CENA ---
# Escudo EPI
@onready var epi_timer: Timer = $TimerEPI

# Bolha de desinformação
@onready var debuff_timer: Timer = $TimerDebuff
@onready var grace_timer: Timer = $TimerGrace
@onready var vision_light: PointLight2D = $VisionLight

# Animação
@onready var animation: AnimatedSprite2D = $Animation

# Áudio em Cena
@onready var audio_epi: AudioStreamPlayer = $AudioEPI

func _ready():
	# Define as cargas iniciais
	epi_charges = max_epi_charges
	current_lives = max_lives

	# Esconde o escudo ao iniciar
	animation.material.set_shader_parameter("active", false)

	# Configura o temporizador - EPI
	epi_timer.one_shot = true
	epi_timer.wait_time = epi_duration
	epi_timer.timeout.connect(deactivate_epi)
	print("Cargas iniciais de EPI: ", epi_charges)
	
	# Configura o temporizador - Bolha de desinformação
	debuff_timer.one_shot = true
	debuff_timer.wait_time = debuff_duration
	debuff_timer.timeout.connect(deactivate_debuff)

	# Configura o temporizador - Período de Graça
	grace_timer.one_shot = true
	grace_timer.wait_time = grace_duration
	grace_timer.timeout.connect(deactivate_grace_period)
	
	# Configura checkpoint inicial do jogador - Tenda de contenção
	checkpoint_position = global_position
	tent_checkpoint_position = global_position
	
	# Começa com a luz desligada e só acende quando o sinal da Bolha for true
	vision_light.enabled = false

func _physics_process(delta):
	# Trava a movimentação enquanto estiver piscando de dano ou morto
	if is_taking_damage or current_lives <= 0:
		velocity = Vector2.ZERO
		return

	# Pega a direção que o jogador apertou (setinhas ou WASD)
	var direction = Input.get_vector("left", "right", "up", "down")
	
	# Inverte os controles se a Bolha de Desinformação estiver ativa
	if is_debuffed:
		direction *= -1
		
	# 3. Aplica a velocidade baseada na direção escolhida
	velocity = direction * speed
	move_and_slide()
	
	# Atualiza os sprites de corrida (4 direções) ou parado (idle)
	_update_movement_animation(direction)
	
	# Ativação do EPI
	if Input.is_action_just_pressed("epi"):
		activate_epi()

# Função de ativação do EPI
func activate_epi():
	if is_shielded or is_taking_damage or epi_charges <= 0 or current_lives <= 0:
		print("EPI indisponível!")
		return

	epi_charges -= 1
	is_shielded = true
	
	# LIGA A AURA DO SHADER:
	animation.material.set_shader_parameter("active", true)
	
	audio_epi.play()
	
	epi_timer.start()
	shield_state_changed.emit(true)
	epi_charges_changed.emit(epi_charges)
	print("EPI ativado! Cargas restantes: ", epi_charges)

# Função de desativação do EPI
func deactivate_epi():
	is_shielded = false
	
	# DESLIGA A AURA DO SHADER:
	animation.material.set_shader_parameter("active", false)
	
	audio_epi.stop()
	
	shield_state_changed.emit(false)
	print("EPI desativado.")

# Função que detecta tomada de dano
func take_damage():
	# Impede dano se já morreu, se está piscando (inalvejável) ou se já tomou dano neste frame físico
	if current_lives <= 0 or is_taking_damage or (Engine.get_physics_frames() - last_damage_frame) <= 1:
		return

	# O EPI protege contra vírus e bactérias
	if is_shielded:
		print("O EPI bloqueou o dano!")
		return

	last_damage_frame = Engine.get_physics_frames()

	# Perde uma vida
	current_lives -= 1
	AudioManager.play_sfx("damage")
	lives_changed.emit(current_lives)
	print("Vida perdida! Vidas restantes: ", current_lives)

	# Fica parado e inalvejável imediatamente (evita recoletar o componente que vai cair)
	is_taking_damage = true
	velocity = Vector2.ZERO

	# Se estiver carregando um componente, ele cai no local da colisão
	if not carried_component.is_empty():
		var dropped_type = carried_component
		var dropped_position = global_position

		carried_component = ""

		inventory_changed.emit("")
		component_dropped.emit(dropped_type, dropped_position)

		print("Componente derrubado: ", dropped_type)
		print("Posição da queda: ", dropped_position)

	# Verifica se todas as vidas acabaram (GAME OVER)
	if current_lives <= 0:
		stop_player(true)
		print("Tocando animação de death...")

		# Aguarda a animação de death terminar antes de emitir o Game Over
		if animation.sprite_frames != null and animation.sprite_frames.has_animation(anim_death):
			if not animation.sprite_frames.get_animation_loop(anim_death):
				await animation.animation_finished
			else:
				push_warning("Player: Desative o Loop da animação 'death' no SpriteFrames!")
				await get_tree().create_timer(1.5, false).timeout

		print("GAME OVER!")
		game_over.emit()
		return
	
	# Se ainda tiver vidas: congela o sprite atual, pisca por 2 segundos e depois vai ao checkpoint
	animation.pause()
	
	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()
		
	damage_tween = create_tween()
	var blink_cycles: int = 8
	var half_step: float = damage_blink_duration / float(blink_cycles * 2)
	
	for i in range(blink_cycles):
		damage_tween.tween_property(animation, "modulate:a", 0.2, half_step)
		damage_tween.tween_property(animation, "modulate:a", 1.0, half_step)
		
	damage_tween.tween_callback(_finish_damage_respawn)

# Função de ativação da Bolha de Desinformação
func activate_debuff():
	if current_lives <= 0 or is_taking_damage or is_debuffed:
		return

	is_debuffed = true
	is_in_grace_period = false

	grace_timer.stop()
	debuff_timer.start()

	debuff_state_changed.emit(true)
	grace_state_changed.emit(false)

	# --- EFEITO AMONG US (Fechando a visão) ---
	vision_light.enabled = true
	vision_light.texture_scale = 15.0 # Começa gigante, cobrindo o mapa
	
	AudioManager.play_sfx("debuff_in")
	
	var tween = create_tween()
	# Faz a luz encolher rapidamente (0.5s) até o tamanho da bolha (scale 3.0)
	tween.tween_property(vision_light, "texture_scale", 3.0, 0.5).set_trans(Tween.TRANS_SINE)

	print("Bolha de Desinformação ativada!")
	
# Função visual do fim do debuff
func _play_debuff_end_animation():
	AudioManager.play_sfx("debuff_out")
	var tween = create_tween()
	# Faz a luz explodir (alargar) em 0.5s
	tween.tween_property(vision_light, "texture_scale", 15.0, 0.5).set_trans(Tween.TRANS_SINE)
	
	# Quando o alargamento terminar (exatos 0.5s depois):
	tween.tween_callback(func():
		vision_light.enabled = false # Apaga o clarão
		vision_light.texture_scale = 3.0 # Reseta o tamanho pra próxima vez
		debuff_state_changed.emit(false) # Avisa a fase para clarear o mapa
	)

# Função para paralisar player (fim de jogo)
func stop_player(play_death_anim: bool = false) -> void:
	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()
	animation.modulate.a = 1.0
	is_taking_damage = false

	clear_temporary_effects()
	velocity = Vector2.ZERO
	set_physics_process(false)
	set_process_unhandled_input(false)

	# Se morreu por vidas zeradas (ou se foi solicitado), mantém/toca a animação de death
	if play_death_anim or current_lives <= 0:
		if animation.sprite_frames != null and animation.sprite_frames.has_animation(anim_death):
			if animation.animation != anim_death:
				animation.play(anim_death)
	else:
		animation.play(anim_idle)

# Função de desativação da Bolha de Desinformação
func deactivate_debuff():
	is_debuffed = false
	
	_play_debuff_end_animation() # Chama a abertura da luz

	print("Bolha de Desinformação encerrada!")

	# O período de graça só começa se o jogador
	# estiver fora de uma área segura.
	if not is_in_safe_area:
		is_in_grace_period = true
		animation.modulate.a = 0.5
		grace_timer.start()
		grace_state_changed.emit(true)

# Função que remove a Bolha de Desinformação ao entrar em um Núcleo de Pesquisa
func remove_debuff_at_research_center():
	debuff_timer.stop()
	grace_timer.stop()

	is_debuffed = false
	is_in_grace_period = false
	
	_play_debuff_end_animation() # Chama a abertura da luz
	
	grace_state_changed.emit(false)

	print("Bolha removida pelo Núcleo de Pesquisa!")

# Função que encerra o período de graça
func deactivate_grace_period():
	is_in_grace_period = false
	animation.modulate.a = 1.0
	grace_state_changed.emit(false)

	print("Período de graça encerrado!")

# Função que registra se o jogador está em uma área segura
func set_in_safe_area(is_inside: bool):
	if is_inside:
		if skip_next_shelter_audio:
			skip_next_shelter_audio = false
		else:
			is_waiting_shelter_audio = true
			_play_shelter_audio_delayed()
			
		safe_area_count += 1
		# Se entrou em um abrigo, encerra eventual período de graça residual
		if is_in_grace_period:
			grace_timer.stop()
			deactivate_grace_period()
	else:
		safe_area_count = max(0, safe_area_count - 1)
	
	is_in_safe_area = (safe_area_count > 0)

# Inicia um pequeno timer invisível (0.05s). Se um item for coletado nesse tempo, o áudio é cancelado.
func _play_shelter_audio_delayed():
	await get_tree().create_timer(0.05).timeout
	if is_waiting_shelter_audio:
		AudioManager.play_sfx("shelter", -12.0)
		is_waiting_shelter_audio = false

# Função que consulta se a Nuvem pode detectar o jogador
func can_be_detected_by_cloud():
	return not is_debuffed and not is_in_grace_period and not is_taking_damage

# Função que identifica coleta do componente
func collect_component(component_type: String, medical_room_checkpoint: Vector2 = Vector2.INF):
	# Impede a coleta se o jogador estiver morto ou piscando de dano
	if current_lives <= 0 or is_taking_damage:
		return false

	# Impede a coleta se o jogador já estiver carregando algo
	if not carried_component.is_empty():
		print("Você já está carregando um componente!")
		return false

	# Impede componentes sem identificação
	if component_type.is_empty():
		return false

	# Cancela IMEDIATAMENTE o som de entrada no abrigo
	is_waiting_shelter_audio = false

	# Guarda o componente no inventário
	carried_component = component_type
	AudioManager.play_sfx("collect")
	
	# Só atualiza o checkpoint se vier de uma Sala Médica (e não do chão do corredor)
	if medical_room_checkpoint != Vector2.INF:
		set_checkpoint(medical_room_checkpoint)
		print("Checkpoint atualizado para a Sala Médica: ", checkpoint_position)

	inventory_changed.emit(carried_component)

	print("Componente coletado: ", carried_component)

	return true

# Função que identifica entrega do componente
func deliver_component() -> bool:
	# Não há nada para entregar
	if carried_component.is_empty():
		return false

	# Guarda temporariamente o nome do componente entregue
	var delivered_type = carried_component

	# Cancela IMEDIATAMENTE o som de entrada no abrigo (Tenda)
	is_waiting_shelter_audio = false

	# Esvazia o inventário
	carried_component = ""
	AudioManager.play_sfx("deliver")

	inventory_changed.emit("")
	component_delivered.emit(delivered_type)

	print("Componente entregue: ", delivered_type)
	
	# Determina novo checkpoint
	set_checkpoint(tent_checkpoint_position)
	print("Checkpoint atualizado para a Tenda de Contenção.")

	return true

# Função pra setar checkpoint
func set_checkpoint(position: Vector2):
	checkpoint_position = position

# Função pra limpar todos efeitos caso jogador dê game over
func clear_temporary_effects() -> void:
	epi_timer.stop()
	debuff_timer.stop()
	grace_timer.stop()

	var had_shield = is_shielded
	var had_debuff = is_debuffed
	var had_grace = is_in_grace_period

	is_shielded = false
	is_debuffed = false
	is_in_grace_period = false
	is_waiting_shelter_audio = false

	# GARANTE QUE A AURA DESLIGUE SE DER GAME OVER:
	animation.material.set_shader_parameter("active", false)
	audio_epi.stop()
	animation.modulate.a = 1.0

	if had_shield: shield_state_changed.emit(false)
	if had_debuff: debuff_state_changed.emit(false)
	if had_grace: grace_state_changed.emit(false)

# Atualiza a animação do jogador entre idle e as 4 direções de corrida
func _update_movement_animation(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		if animation.animation != anim_idle or not animation.is_playing():
			animation.play(anim_idle)
		return

	var target_anim: StringName
	if absf(direction.x) >= absf(direction.y):
		target_anim = anim_run_right if direction.x > 0.0 else anim_run_left
	else:
		target_anim = anim_run_down if direction.y > 0.0 else anim_run_up

	if animation.animation != target_anim or not animation.is_playing():
		animation.play(target_anim)

# Finaliza o efeito de piscar após tomar dano e reposiciona no checkpoint
func _finish_damage_respawn() -> void:
	animation.modulate.a = 1.0
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	is_taking_damage = false
	skip_next_shelter_audio = true # Engole o som de entrada no abrigo ao renascer
	animation.play(anim_idle)
	print("Jogador retornou ao checkpoint: ", checkpoint_position)
	
# --- CÓDIGO TEMPORÁRIO PARA TESTES (DEBUG) ---
func _unhandled_input(event: InputEvent) -> void:
	# Verifica se foi uma tecla do teclado pressionada
	if event is InputEventKey and event.pressed and not event.echo:
		
		# TECLA 1: Toma dano (Aperte 3 vezes para testar o Game Over e a animação de morte)
		if event.keycode == KEY_1:
			print("DEBUG: Forçando Dano!")
			take_damage()
			
		# TECLA 2: Ativa a Bolha de Desinformação (Debuff)
		elif event.keycode == KEY_2:
			print("DEBUG: Forçando Bolha!")
			activate_debuff()
			
		# TECLA 3: Limpa a Bolha (Simulando a entrada em um Núcleo de Pesquisa)
		elif event.keycode == KEY_3:
			print("DEBUG: Forçando cura da Bolha!")
			remove_debuff_at_research_center()
