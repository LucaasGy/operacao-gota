extends CharacterBody2D

# --- CONFIGURAÇÕES.constantes ---
# Jogador
@export var speed: float = 200.0

# Vidas
@export var max_lives: int = 3

# Escudo EPI
@export var max_epi_charges: int = 3
@export var epi_duration: float = 2.0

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
@onready var epi_sprite: Sprite2D = $Animation/ShieldEPI

# Bolha de desinformação
@onready var debuff_timer: Timer = $TimerDebuff
@onready var grace_timer: Timer = $TimerGrace
@onready var vision_light: PointLight2D = $VisionLight

func _ready():
	# Define as cargas iniciais
	epi_charges = max_epi_charges
	current_lives = max_lives

	# Esconde o escudo ao iniciar
	epi_sprite.visible = false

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
	debuff_state_changed.connect(func(is_active: bool): vision_light.enabled = is_active)

func _physics_process(delta):
	# Pega a direção que o jogador apertou (setinhas ou WASD)
	var direction = Input.get_vector("left", "right", "up", "down")
	
	# Inverte os controles se a Bolha de Desinformação estiver ativa
	if is_debuffed:
		direction *= -1
		
	# 3. Aplica a velocidade baseada na direção escolhida
	velocity = direction * speed
	move_and_slide()
	
	# Ativação do EPI
	if Input.is_action_just_pressed("epi"):
		activate_epi()

# Função de ativação do EPI
func activate_epi():
	# Não permite ativar sem cargas, enquanto já estiver ativo ou se estiver morto
	if is_shielded or epi_charges <= 0 or current_lives <= 0:
		print("EPI indisponível!")
		return

	# Consome uma carga e ativa a proteção
	epi_charges -= 1
	is_shielded = true
	epi_sprite.visible = true
	epi_timer.start()

	shield_state_changed.emit(true)
	epi_charges_changed.emit(epi_charges)
	
	print("EPI ativado! Cargas restantes: ", epi_charges)

# Função de desativação do EPI
func deactivate_epi():
	# Encerra a proteção após 2 segundos
	is_shielded = false
	epi_sprite.visible = false
	shield_state_changed.emit(false)
	
	print("EPI desativado.")

# Função que detecta tomada de dano
func take_damage():
	# Impede dano se o jogador já morreu ou se já tomou dano neste frame físico (ou no imediatamente anterior, enquanto o teleporte atualiza)
	if current_lives <= 0 or (Engine.get_physics_frames() - last_damage_frame) <= 1:
		return

	# O EPI protege contra vírus e bactérias
	if is_shielded:
		print("O EPI bloqueou o dano!")
		return

	last_damage_frame = Engine.get_physics_frames()

	# Perde uma vida
	current_lives -= 1
	lives_changed.emit(current_lives)
	print("Vida perdida! Vidas restantes: ", current_lives)

	# Se estiver carregando um componente, ele cai no local da colisão
	if not carried_component.is_empty():
		var dropped_type = carried_component
		var dropped_position = global_position

		carried_component = ""

		inventory_changed.emit("")
		component_dropped.emit(dropped_type, dropped_position)

		print("Componente derrubado: ", dropped_type)
		print("Posição da queda: ", dropped_position)

	# Verifica se todas as vidas acabaram
	if current_lives <= 0:
		stop_player()

		print("GAME OVER!")

		game_over.emit()
		return
	
	# Retorna ao checkpoint se ainda tiver vidas
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	is_in_safe_area = true

	print("Jogador retornou ao checkpoint: ", checkpoint_position)

# Função de ativação da Bolha de Desinformação
func activate_debuff():
	if current_lives <= 0 or is_debuffed:
		return

	is_debuffed = true
	is_in_grace_period = false

	grace_timer.stop()
	debuff_timer.start()

	debuff_state_changed.emit(true)
	grace_state_changed.emit(false)

	print("Bolha de Desinformação ativada!")

# Função para paralizar player (fim de jogo)
func stop_player() -> void:
	clear_temporary_effects()
	velocity = Vector2.ZERO
	set_physics_process(false)
	set_process_unhandled_input(false)

# Função de desativação da Bolha de Desinformação
func deactivate_debuff():
	is_debuffed = false
	debuff_state_changed.emit(false)

	print("Bolha de Desinformação encerrada!")

	# O período de graça só começa se o jogador
	# estiver fora de uma área segura.
	if not is_in_safe_area:
		is_in_grace_period = true
		grace_timer.start()
		grace_state_changed.emit(true)

# Função que remove a Bolha de Desinformação ao entrar em um Núcleo de Pesquisa
func remove_debuff_at_research_center():
	debuff_timer.stop()
	grace_timer.stop()

	is_debuffed = false
	is_in_grace_period = false

	debuff_state_changed.emit(false)
	grace_state_changed.emit(false)

	print("Bolha removida pelo Núcleo de Pesquisa!")

# Função que encerra o período de graça
func deactivate_grace_period():
	is_in_grace_period = false
	grace_state_changed.emit(false)

	print("Período de graça encerrado!")

# Função que registra se o jogador está em uma área segura
func set_in_safe_area(is_inside: bool):
	if is_inside:
		safe_area_count += 1
		# Se entrou em um abrigo, encerra eventual período de graça residual
		if is_in_grace_period:
			grace_timer.stop()
			deactivate_grace_period()
	else:
		safe_area_count = max(0, safe_area_count - 1)
	
	is_in_safe_area = (safe_area_count > 0)

# Função que consulta se a Nuvem pode detectar o jogador
func can_be_detected_by_cloud():
	return not is_debuffed and not is_in_grace_period

# Função que identifica coleta do componente
func collect_component(component_type: String, medical_room_checkpoint: Vector2 = Vector2.INF):
	# Impede a coleta se o jogador estiver morto
	if current_lives <= 0:
		return false

	# Impede a coleta se o jogador já estiver carregando algo
	if not carried_component.is_empty():
		print("Você já está carregando um componente!")
		return false

	# Impede componentes sem identificação
	if component_type.is_empty():
		return false

	# Guarda o componente no inventário
	carried_component = component_type
	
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

	# Esvazia o inventário
	carried_component = ""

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
	# Interrompe os temporizadores
	epi_timer.stop()
	debuff_timer.stop()
	grace_timer.stop()

	# Guarda os estados anteriores
	var had_shield = is_shielded
	var had_debuff = is_debuffed
	var had_grace = is_in_grace_period

	# Desativa os efeitos
	is_shielded = false
	is_debuffed = false
	is_in_grace_period = false

	# Esconde o escudo
	epi_sprite.visible = false

	# Avisa os outros sistemas quando necessário
	if had_shield:
		shield_state_changed.emit(false)

	if had_debuff:
		debuff_state_changed.emit(false)

	if had_grace:
		grace_state_changed.emit(false)
