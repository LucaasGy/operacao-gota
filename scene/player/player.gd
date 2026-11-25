extends CharacterBody2D

# --- SINAIS ---
# Bolha de Desinformação
signal debuff_state_changed(is_active: bool)
signal grace_state_changed(is_active: bool)

# Escudo EPI
signal shield_state_changed(is_active: bool)
signal epi_charges_changed(charges_left: int)

# Vidas e derrota
signal lives_changed(lives_left: int)
signal game_over

# Inventário de componentes
signal inventory_changed(component_type: String)
signal component_delivered(component_type: String)
signal component_dropped(component_type: String, drop_position: Vector2)

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Animações e Dano")
@export var damage_blink_duration: float = 2.0
@export var anim_idle: StringName = &"idle"
@export var anim_run_up: StringName = &"run_up"
@export var anim_run_down: StringName = &"run_down"
@export var anim_run_left: StringName = &"run_left"
@export var anim_run_right: StringName = &"run_right"
@export var anim_death: StringName = &"death"

@export_group("Status Jogador")
@export var speed: float = 200.0
@export var max_lives: int = 3
@export var max_epi_charges: int = 3
@export var epi_duration: float = 3.0
@export var debuff_duration: float = 8.0
@export var grace_duration: float = 2.0
@export var debuff_vision_scale: float = 2.0

# --- VARIÁVEIS DE ESTADO ---
# Bolha de Desinformação e áreas seguras
var is_debuffed: bool = false
var is_in_grace_period: bool = false
var is_in_safe_area: bool = false
var safe_area_count: int = 0 # Contador para suportar sobreposição de múltiplas áreas seguras

# Escudo EPI
var is_shielded: bool = false
var epi_charges: int = 0

# Inventário (vazio quando o jogador não carrega nenhum componente)
var carried_component: String = ""

# Vidas e controle de dano
var current_lives: int = 0
var last_damage_frame: int = -1 # Evita múltiplos danos no mesmo frame físico
var is_taking_damage: bool = false
var damage_tween: Tween = null

# Checkpoints de renascimento
var checkpoint_position: Vector2      # Checkpoint ativo atual
var tent_checkpoint_position: Vector2 # Checkpoint padrão (Tenda de Contenção)

# Controle de áudio híbrido para abrigos
var skip_next_shelter_audio: bool = true  # Evita tocar som de abrigo ao spawnar ou renascer
var is_waiting_shelter_audio: bool = false # Janela para cancelar som do abrigo se houver coleta/entrega

# --- REFERÊNCIAS AOS NÓS DA CENA ---
@onready var epi_timer: Timer = $TimerEPI
@onready var debuff_timer: Timer = $TimerDebuff
@onready var grace_timer: Timer = $TimerGrace
@onready var vision_light: PointLight2D = $VisionLight
@onready var animation: AnimatedSprite2D = $Animation
@onready var audio_epi: AudioStreamPlayer = $AudioEPI


func _ready() -> void:
	epi_charges = max_epi_charges
	current_lives = max_lives

	# Garante que a aura visual do escudo comece desligada
	animation.material.set_shader_parameter("active", false)

	# Configura o temporizador do Escudo EPI
	epi_timer.one_shot = true
	epi_timer.wait_time = epi_duration
	epi_timer.timeout.connect(deactivate_epi)
	print("Cargas iniciais de EPI: ", epi_charges)

	# Configura o temporizador da Bolha de Desinformação
	debuff_timer.one_shot = true
	debuff_timer.wait_time = debuff_duration
	debuff_timer.timeout.connect(deactivate_debuff)

	# Configura o temporizador do Período de Graça
	grace_timer.one_shot = true
	grace_timer.wait_time = grace_duration
	grace_timer.timeout.connect(deactivate_grace_period)

	# Define a posição inicial (Tenda de Contenção) como primeiro checkpoint
	checkpoint_position = global_position
	tent_checkpoint_position = global_position

	# A luz de visão reduzida só é ativada durante o debuff da Bolha
	vision_light.enabled = false


func _physics_process(_delta: float) -> void:
	# Bloqueia movimento durante a animação de dano ou após a morte
	if is_taking_damage or current_lives <= 0:
		velocity = Vector2.ZERO
		return

	var direction: Vector2 = Input.get_vector("left", "right", "up", "down")

	# Inverte os controles enquanto a Bolha de Desinformação estiver ativa
	if is_debuffed:
		direction *= -1.0

	velocity = direction * speed
	move_and_slide()

	_update_movement_animation(direction)

	if Input.is_action_just_pressed("epi"):
		activate_epi()


# --- CÓDIGO TEMPORÁRIO PARA TESTES (DEBUG) ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# TECLA 1: Aplica dano (pressione 3 vezes para testar o Game Over)
		if event.keycode == KEY_1:
			print("DEBUG: Forçando Dano!")
			take_damage()
		# TECLA 2: Ativa a Bolha de Desinformação
		elif event.keycode == KEY_2:
			print("DEBUG: Forçando Bolha!")
			activate_debuff()
		# TECLA 3: Remove a Bolha simulando entrada em um Núcleo de Pesquisa
		elif event.keycode == KEY_3:
			print("DEBUG: Forçando cura da Bolha!")
			remove_debuff_at_research_center()


# --- ESCUDO EPI ---
# Ativa a invulnerabilidade temporária contra patógenos consumindo uma carga
func activate_epi() -> void:
	if is_shielded or is_taking_damage or epi_charges <= 0 or current_lives <= 0:
		print("EPI indisponível!")
		return

	epi_charges -= 1
	is_shielded = true

	animation.material.set_shader_parameter("active", true)
	audio_epi.play()

	epi_timer.start()
	shield_state_changed.emit(true)
	epi_charges_changed.emit(epi_charges)
	print("EPI ativado! Cargas restantes: ", epi_charges)


# Encerra o Escudo EPI ao término do temporizador
func deactivate_epi() -> void:
	is_shielded = false
	animation.material.set_shader_parameter("active", false)
	audio_epi.stop()
	shield_state_changed.emit(false)
	print("EPI desativado.")


# --- DANO E FIM DE JOGO ---
# Aplica dano ao jogador, derruba item carregado e trata morte ou retorno ao checkpoint
func take_damage() -> void:
	# Evita dano duplicado, durante invulnerabilidade de piscar ou após a morte
	if current_lives <= 0 or is_taking_damage or (Engine.get_physics_frames() - last_damage_frame) <= 1:
		return

	if is_shielded:
		print("O EPI bloqueou o dano!")
		return

	last_damage_frame = Engine.get_physics_frames()
	current_lives -= 1
	AudioManager.play_sfx("damage")
	lives_changed.emit(current_lives)
	print("Vida perdida! Vidas restantes: ", current_lives)

	# Congela o jogador imediatamente para evitar recoletar o componente derrubado
	is_taking_damage = true
	velocity = Vector2.ZERO

	# Se estiver carregando um item, derruba-o no local da colisão
	if not carried_component.is_empty():
		var dropped_type: String = carried_component
		var dropped_position: Vector2 = global_position

		carried_component = ""
		inventory_changed.emit("")
		component_dropped.emit(dropped_type, dropped_position)

		print("Componente derrubado: ", dropped_type)
		print("Posição da queda: ", dropped_position)

	# Verifica Game Over por vidas zeradas
	if current_lives <= 0:
		stop_player(true)
		print("Tocando animação de death...")

		# Aguarda o fim da animação de morte antes de disparar o sinal de Game Over
		if animation.sprite_frames != null and animation.sprite_frames.has_animation(anim_death):
			if not animation.sprite_frames.get_animation_loop(anim_death):
				await animation.animation_finished
			else:
				push_warning("Player: Desative o Loop da animação 'death' no SpriteFrames!")
				await get_tree().create_timer(1.5, false).timeout

		print("GAME OVER!")
		game_over.emit()
		return

	# Caso ainda tenha vidas, pisca no local por alguns segundos antes de retornar ao checkpoint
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


# Paralisa completamente o jogador no encerramento da fase (vitória ou derrota)
func stop_player(play_death_anim: bool = false) -> void:
	if damage_tween != null and damage_tween.is_valid():
		damage_tween.kill()
	animation.modulate.a = 1.0
	is_taking_damage = false

	clear_temporary_effects()
	velocity = Vector2.ZERO
	set_physics_process(false)
	set_process_unhandled_input(false)

	if play_death_anim or current_lives <= 0:
		if animation.sprite_frames != null and animation.sprite_frames.has_animation(anim_death):
			if animation.animation != anim_death:
				animation.play(anim_death)
	else:
		animation.play(anim_idle)


# Limpa temporizadores, efeitos visuais e sinais de estados temporários
func clear_temporary_effects() -> void:
	epi_timer.stop()
	debuff_timer.stop()
	grace_timer.stop()

	var had_shield: bool = is_shielded
	var had_debuff: bool = is_debuffed
	var had_grace: bool = is_in_grace_period

	is_shielded = false
	is_debuffed = false
	is_in_grace_period = false
	is_waiting_shelter_audio = false
	vision_light.enabled = false

	animation.material.set_shader_parameter("active", false)
	audio_epi.stop()
	animation.modulate.a = 1.0

	if had_shield:
		shield_state_changed.emit(false)
	if had_debuff:
		debuff_state_changed.emit(false)
	if had_grace:
		grace_state_changed.emit(false)


# --- BOLHA DE DESINFORMAÇÃO E ÁREAS SEGURAS ---
# Ativa o debuff de controles invertidos e visão reduzida
func activate_debuff() -> void:
	if current_lives <= 0 or is_taking_damage or is_debuffed:
		return

	is_debuffed = true
	is_in_grace_period = false

	grace_timer.stop()
	debuff_timer.start()

	debuff_state_changed.emit(true)
	grace_state_changed.emit(false)

	# Inicia com a luz cobrindo o mapa e reduz o raio em 0.5s até o campo de visão da bolha
	vision_light.enabled = true
	vision_light.texture_scale = 15.0

	AudioManager.play_sfx("debuff_in")

	var tween := create_tween()
	tween.tween_property(vision_light, "texture_scale", debuff_vision_scale, 0.5).set_trans(Tween.TRANS_SINE)

	print("Bolha de Desinformação ativada!")


# Encerra o debuff por tempo e inicia o período de graça fora de abrigos
func deactivate_debuff() -> void:
	is_debuffed = false
	_play_debuff_end_animation()
	print("Bolha de Desinformação encerrada!")

	# O período de graça só é concedido se o jogador estiver fora de uma área segura
	if not is_in_safe_area:
		is_in_grace_period = true
		animation.modulate.a = 0.5
		grace_timer.start()
		grace_state_changed.emit(true)


# Remove imediatamente o debuff ao entrar em um Núcleo de Pesquisa
func remove_debuff_at_research_center() -> void:
	debuff_timer.stop()
	grace_timer.stop()

	is_debuffed = false
	is_in_grace_period = false

	_play_debuff_end_animation()
	grace_state_changed.emit(false)

	print("Bolha removida pelo Núcleo de Pesquisa!")


# Encerra a imunidade temporária pós-debuff
func deactivate_grace_period() -> void:
	is_in_grace_period = false
	animation.modulate.a = 1.0
	grace_state_changed.emit(false)
	print("Período de graça encerrado!")


# Controla entrada e saída de abrigos usando contagem para áreas sobrepostas
func set_in_safe_area(is_inside: bool) -> void:
	if is_inside:
		if skip_next_shelter_audio:
			skip_next_shelter_audio = false
		else:
			is_waiting_shelter_audio = true
			_play_shelter_audio_delayed()

		safe_area_count += 1
		# Encerra período de graça residual ao entrar em um abrigo
		if is_in_grace_period:
			grace_timer.stop()
			deactivate_grace_period()
	else:
		safe_area_count = max(0, safe_area_count - 1)

	is_in_safe_area = (safe_area_count > 0)


# Informa à Nuvem se o jogador está elegível para ser detectado
func can_be_detected_by_cloud() -> bool:
	return not is_debuffed and not is_in_grace_period and not is_taking_damage


# --- INVENTÁRIO E CHECKPOINTS ---
# Tenta coletar um componente; atualiza o checkpoint quando fornecido por uma Sala Médica
func collect_component(component_type: String, medical_room_checkpoint: Vector2 = Vector2.INF) -> bool:
	if current_lives <= 0 or is_taking_damage:
		return false

	if not carried_component.is_empty():
		print("Você já está carregando um componente!")
		return false

	if component_type.is_empty():
		return false

	# Cancela o som genérico de entrada no abrigo para priorizar o som de coleta
	is_waiting_shelter_audio = false

	carried_component = component_type
	AudioManager.play_sfx("collect")

	# Atualiza o checkpoint apenas quando o item vem de uma Sala Médica (não do chão)
	if medical_room_checkpoint != Vector2.INF:
		set_checkpoint(medical_room_checkpoint)
		print("Checkpoint atualizado para a Sala Médica: ", checkpoint_position)

	inventory_changed.emit(carried_component)
	print("Componente coletado: ", carried_component)
	return true


# Entrega o componente carregado na Tenda de Contenção e redefine o checkpoint padrão
func deliver_component() -> bool:
	if carried_component.is_empty():
		return false

	var delivered_type: String = carried_component

	# Cancela o som genérico de entrada no abrigo para priorizar o som de entrega
	is_waiting_shelter_audio = false

	carried_component = ""
	AudioManager.play_sfx("deliver")

	inventory_changed.emit("")
	component_delivered.emit(delivered_type)
	print("Componente entregue: ", delivered_type)

	set_checkpoint(tent_checkpoint_position)
	print("Checkpoint atualizado para a Tenda de Contenção.")
	return true


# Define a posição global de renascimento do jogador
func set_checkpoint(new_position: Vector2) -> void:
	checkpoint_position = new_position


# --- MÉTODOS AUXILIARES PRIVADOS ---
# Expande a luz de visão ao fim do debuff e avisa a fase para remover o escurecimento
func _play_debuff_end_animation() -> void:
	AudioManager.play_sfx("debuff_out")
	var tween := create_tween()
	tween.tween_property(vision_light, "texture_scale", 15.0, 0.5).set_trans(Tween.TRANS_SINE)

	tween.tween_callback(func() -> void:
		vision_light.enabled = false
		vision_light.texture_scale = debuff_vision_scale
		debuff_state_changed.emit(false)
	)


# Aguarda 0.05s antes de tocar o som de abrigo, permitindo cancelamento por coleta ou entrega simultânea
func _play_shelter_audio_delayed() -> void:
	await get_tree().create_timer(0.05).timeout
	if is_waiting_shelter_audio:
		AudioManager.play_sfx("shelter", -12.0)
		is_waiting_shelter_audio = false


# Seleciona a animação de idle ou corrida nas 4 direções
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


# Conclui o tempo de dano e reposiciona o jogador no checkpoint ativo
func _finish_damage_respawn() -> void:
	animation.modulate.a = 1.0
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	is_taking_damage = false
	skip_next_shelter_audio = true # Suprime o som de abrigo ao renascer dentro de uma área segura
	animation.play(anim_idle)
	print("Jogador retornou ao checkpoint: ", checkpoint_position)
