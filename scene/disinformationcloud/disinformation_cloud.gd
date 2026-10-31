extends Area2D

# Máquina de Estados: define o que a Nuvem está fazendo neste exato momento
enum CloudState {
	PATROLLING_ZONE,      # Oscilando esquerda/direita dentro da zona enquanto o tempo corre
	MOVING_TO_NEXT_ZONE,  # Viajando em linha reta para o centro da próxima zona da sequência
	CHASING,              # Perseguindo o jogador pelo mapa
	RETURNING_TO_ZONE     # Voltando fisicamente ao centro da zona após perder o aggro
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Controle de Zonas")
# Lista as Area2D das Zonas (Z1, Z2, Z3...) na cena da fase
@export var patrol_zones: Array[Area2D] = []

# Índice da zona onde a Nuvem vai começar (0 = Z1, 1 = Z2, 2 = Z3...)
@export var start_zone_index: int = 0

# Sentido inicial da sequência: 1 para ir subindo (Z1 -> Z2 -> Z3) | -1 para ir descendo (Z3 -> Z2 -> Z1)
@export_enum("Crescente (Z1 -> Zn):1", "Decrescente (Zn -> Z1):-1") var start_zone_step: int = 1

# Opções de tempo (em segundos) que a Nuvem pode sortear ao chegar em uma zona
@export var stay_duration_options: Array[float] = [3.0, 5.0, 7.0]

@export_group("Movimentação e Patrulha")
@export var patrol_speed: float = 110.0          # Velocidade normal de patrulha e retorno
@export var chase_speed: float = 140.0           # Velocidade durante a perseguição
@export var horizontal_pause_duration: float = 1.0 # Tempo parada (1s) nas pontas do movimento esquerda/direita

@export_group("Referências")
# Referência ao nó do Jogador na fase
@export var player: CharacterBody2D = null

# --- VARIÁVEIS DE ESTADO INTERNO ---
var current_state: CloudState = CloudState.PATROLLING_ZONE

var current_zone_index: int = 0       # Qual zona da lista é a zona atual da Nuvem
var zone_step_direction: int = 1      # Controla o vai-e-volta da sequência (Z1 -> Z2 -> Z3 -> Z2 -> Z1)
var chase_origin_zone_index: int = 0  # Guarda em qual zona a perseguição começou

# Controle do movimento esquerda-direita dentro da zona
var horizontal_dir: int = 1           # 1 = direita, -1 = esquerda
var horizontal_pause_timer: float = 0.0 # Cronômetro regressivo para a pausa de 1 segundo nas pontas

# Controle de retorno e detecção de impaciência
var reset_timer_on_return: bool = false # true = sorteia novo tempo ao voltar (morte) | false = retoma tempo pausado
var was_player_in_safe_area: bool = false # Usado para detectar o exato momento em que o jogador sai de um abrigo

# Distância dinâmica da zona atual calculada na hora
var current_patrol_range: float = 0.0

# --- CONTROLE DE ANIMAÇÃO ---
var is_dying: bool = false
var last_position: Vector2

# --- REFERÊNCIAS AOS NÓS DA CENA ---
@onready var stay_timer: Timer = $TimerStay
@onready var animation: AnimatedSprite2D = $Animation


func _ready() -> void:
	# Garante que a Nuvem já nasce tocando a animação parada
	if animation != null:
		animation.play("idle")
	
	# Configura o Timer de permanência na zona
	stay_timer.one_shot = true
	stay_timer.timeout.connect(_on_stay_timer_timeout)

	# Conecta o sensor de colisão da própria Nuvem (para aplicar o debuff ao tocar no Player)
	body_entered.connect(_on_body_entered)

	# Conecta o sinal de perda de vida do Player
	if player != null:
		player.lives_changed.connect(_on_player_lives_changed)
		player.game_over.connect(stop_cloud)
		was_player_in_safe_area = player.is_in_safe_area

	# Posiciona a Nuvem na zona inicial escolhida no Inspector
	if not patrol_zones.is_empty():
		current_zone_index = clampi(start_zone_index, 0, patrol_zones.size() - 1)
		zone_step_direction = start_zone_step
		global_position = patrol_zones[current_zone_index].global_position
		_start_zone_patrol(true)
	else:
		push_warning("Nuvem: Nenhuma Zona foi adicionada na lista 'patrol_zones'!")
	
	last_position = global_position


func _physics_process(delta: float) -> void:
	# Trava de segurança: se estiver morrendo ou sem zonas, não faz nada
	if is_dying or patrol_zones.is_empty():
		return

	# 1. VERIFICAÇÃO DE SEGURANÇA E DETECÇÃO DO JOGADOR
	_check_player_detection()

	# 2. EXECUÇÃO DO ESTADO ATUAL DA NUVEM
	match current_state:
		CloudState.PATROLLING_ZONE:
			_process_patrol_in_zone(delta)

		CloudState.MOVING_TO_NEXT_ZONE:
			_process_move_to_zone_center(delta, false)

		CloudState.CHASING:
			_process_chase(delta)

		CloudState.RETURNING_TO_ZONE:
			_process_move_to_zone_center(delta, true)
	
	# --- 3. LÓGICA DE ANIMAÇÃO ---
	# Calcula para onde a Nuvem se moveu neste frame
	var move_dir = global_position - last_position
	
	if move_dir.length() > 0.1:
		if abs(move_dir.x) > abs(move_dir.y):
			animation.play("right" if move_dir.x > 0 else "left")
		else:
			animation.play("down" if move_dir.y > 0 else "up")
	else:
		# Se o movimento for zero (ex: durante a pausa de 1s na patrulha), toca o idle
		animation.play("idle")
			
	# Atualiza a posição para o frame seguinte
	last_position = global_position

# ==============================================================================
# BLOCO 1: PATRULHA HORIZONTAL (ESQUERDA / DIREITA) E TROCA DE ZONA
# ==============================================================================

# Inicia a patrulha quando a Nuvem chega no centro de uma zona
func _start_zone_patrol(roll_new_time: bool) -> void:
	current_state = CloudState.PATROLLING_ZONE
	horizontal_pause_timer = 0.0
	
	# --- MEDIÇÃO AUTOMÁTICA DA ZONA ---
	var current_zone = patrol_zones[current_zone_index]

	# Procura o nó de Colisão (CollisionShape2D) da zona da fase
	for child in current_zone.get_children():
		if child is CollisionShape2D and child.shape is RectangleShape2D:
			# Pega metade da largura da zona e subtrai 10 pixels de margem de segurança
			current_patrol_range = (child.shape.size.x / 2.0) - 10.0
			break

	if roll_new_time or stay_timer.is_stopped() or stay_timer.time_left <= 0.0:
		# Sorteia 3, 5 ou 7 segundos (Regra 5.1 e 5.4)
		var chosen_time: float = stay_duration_options.pick_random()
		stay_timer.paused = false
		stay_timer.start(chosen_time)
		print("Nuvem: Patrulhando Zona ", current_zone_index + 1, " por ", chosen_time, "s.")
	else:
		# Retoma o tempo de onde parou antes da perseguição
		stay_timer.paused = false
		print("Nuvem: Retomou patrulha na Zona ", current_zone_index + 1, ". Tempo restante: ", snapped(stay_timer.time_left, 0.1), "s.")

# Faz o movimento de ir para a esquerda e direita ao redor do centro da zona
func _process_patrol_in_zone(delta: float) -> void:
	# Se estiver cumprindo a pausa de 1 segundo na ponta, apenas desconta o relógio
	if horizontal_pause_timer > 0.0:
		horizontal_pause_timer -= delta
		return

	var zone_center: Vector2 = patrol_zones[current_zone_index].global_position
	var target_x: float = zone_center.x + (current_patrol_range * horizontal_dir)
	var target_point := Vector2(target_x, zone_center.y)

	# Move suavemente até o limite lateral
	global_position = global_position.move_toward(target_point, patrol_speed * delta)

	# Se chegou no limite lateral, ativa a pausa de 1 segundo e inverte o lado
	if global_position.distance_to(target_point) <= 2.0:
		horizontal_pause_timer = horizontal_pause_duration
		horizontal_dir *= -1


# Roda automaticamente quando o cronômetro de permanência da zona chega a zero
func _on_stay_timer_timeout() -> void:
	if current_state != CloudState.PATROLLING_ZONE:
		return

	# Se só existir 1 zona na fase, sorteia o tempo de novo nela mesma
	if patrol_zones.size() <= 1:
		_start_zone_patrol(true)
		return

	# Calcula a próxima zona respeitando o efeito pêndulo: Z1 -> Z2 -> Z3 -> Z2 -> Z1
	var next_index: int = current_zone_index + zone_step_direction

	# Se bateu no fim ou no início da lista de zonas, inverte o sentido da sequência
	if next_index >= patrol_zones.size():
		zone_step_direction = -1
		next_index = current_zone_index + zone_step_direction
	elif next_index < 0:
		zone_step_direction = 1
		next_index = current_zone_index + zone_step_direction

	current_zone_index = next_index
	current_state = CloudState.MOVING_TO_NEXT_ZONE
	print("Nuvem: Tempo esgotado! Viajando para a Zona ", current_zone_index + 1)


# Move a Nuvem em linha reta (atravessando paredes) até o centro da zona alvo
func _process_move_to_zone_center(delta: float, is_returning_from_chase: bool) -> void:
	var target_center: Vector2 = patrol_zones[current_zone_index].global_position
	global_position = global_position.move_toward(target_center, patrol_speed * delta)

	# Verifica se chegou no centro da zona
	if global_position.distance_to(target_center) <= 4.0:
		global_position = target_center
		if is_returning_from_chase:
			_start_zone_patrol(reset_timer_on_return)
		else:
			_start_zone_patrol(true)


# ==============================================================================
# BLOCO 2: DETECÇÃO DE ZONA, PERSEGUIÇÃO E PUNIÇÃO POR IMPACIÊNCIA
# ==============================================================================

# Função pra verificar detecção de zona do player com a nuvem
func _check_player_detection() -> void:
	if Engine.get_physics_frames() <= 1 or player == null:
		return

	# Verifica se o jogador acabou de colocar o pé para fora de um abrigo neste frame
	var just_exited_safe_area: bool = was_player_in_safe_area and not player.is_in_safe_area
	
	was_player_in_safe_area = player.is_in_safe_area

	# Se o jogador estiver protegido, não pode receber a Bolha.
	# Se a Nuvem estiver perseguindo, encerra a perseguição.
	if not _is_player_vulnerable():
		if current_state == CloudState.CHASING:
			print("Nuvem: Jogador está protegido! Encerrando perseguição.")
			_end_chase_and_return_to_origin()

		return

	# Verifica contato físico em qualquer estado da Nuvem
	if overlaps_body(player):
		_apply_debuff_on_contact()
		return

	# Se já estiver perseguindo, continua a perseguição
	if current_state == CloudState.CHASING:
		return

	var player_zone: int = _get_player_zone_index()
	var cloud_physical_zone: int = _get_cloud_physical_zone_index()

	# Punição por Impaciência: Saiu do abrigo enquanto a Nuvem ainda está na mesma zona
	if just_exited_safe_area and player_zone != -1 and player_zone == cloud_physical_zone:
		print("Nuvem: Punição por Impaciência! Jogador saiu do abrigo na Zona ", player_zone + 1)
		current_zone_index = player_zone
		chase_origin_zone_index = player_zone
		# Reinicia o cronômetro de permanência dessa zona e já o deixa pausado para a perseguição
		var new_time: float = stay_duration_options.pick_random()
		stay_timer.start(new_time)
		stay_timer.paused = true
		current_state = CloudState.CHASING
		return

	# Início Normal de Perseguição: Jogador vulnerável está na zona ocupada pela Nuvem
	if current_state == CloudState.PATROLLING_ZONE and player_zone == current_zone_index:
		print("Nuvem: Jogador detectado na Zona ", current_zone_index + 1, "! Iniciando perseguição.")
		chase_origin_zone_index = current_zone_index
		stay_timer.paused = true # Pausa o cronômetro de permanência
		current_state = CloudState.CHASING


# Movimento de perseguição contínua atrás do jogador
func _process_chase(delta: float) -> void:
	if player == null:
		return

	global_position = global_position.move_toward(
		player.global_position,
		chase_speed * delta
	)

# Função pra parar a Nuvem de Desinformação
func stop_cloud() -> void:
	stay_timer.stop()
	set_physics_process(false)
	set_deferred("monitoring", false)


# Quando a Nuvem encosta fisicamente no Jogador
func _on_body_entered(body: Node2D) -> void:
	if body != player or not _is_player_vulnerable():
		return

	_apply_debuff_on_contact()


# Encerra a perseguição e manda voltar para a zona onde a perseguição começou
func _end_chase_and_return_to_origin() -> void:
	current_zone_index = chase_origin_zone_index
	# Se o timer estava rodando (foi pausado no meio da patrulha), apenas retoma; se estava parado, sorteia novo
	reset_timer_on_return = stay_timer.is_stopped() or (stay_timer.time_left <= 0.0)
	current_state = CloudState.RETURNING_TO_ZONE


# Quando o jogador perde 1 vida para um Vírus/Bactéria
func _on_player_lives_changed(lives_left: int) -> void:
	if lives_left <= 0:
		stop_cloud()
		return

	# Só interrompe e força retorno se houver uma perseguição em andamento
	if current_state != CloudState.CHASING:
		return

	stay_timer.stop()

	# Descobre em qual zona a Nuvem estava no exato momento da morte do jogador
	var zone_at_death: int = _get_cloud_physical_zone_index()
	if zone_at_death != -1:
		current_zone_index = zone_at_death

	reset_timer_on_return = true # Ao chegar no centro, sorteia um NOVO tempo de permanência
	current_state = CloudState.RETURNING_TO_ZONE
	print("Nuvem: Jogador perdeu vida! Retornando ao centro da Zona ", current_zone_index + 1)


# ==============================================================================
# BLOCO 3: FUNÇÕES AUXILIARES DE CONSULTA
# ==============================================================================

# Consulta o Player.gd para saber se ele está vulnerável
func _is_player_vulnerable() -> bool:
	if player == null or player.current_lives <= 0:
		return false
	if player.is_in_safe_area:
		return false
	if player.has_method("can_be_detected_by_cloud"):
		return player.can_be_detected_by_cloud()
	return true


# Descobre em qual Zona (índice da lista) o Jogador está pisando agora
func _get_player_zone_index() -> int:
	# Prioriza verificar se o jogador já está tocando na zona atual da Nuvem
	if current_zone_index >= 0 and current_zone_index < patrol_zones.size():
		if patrol_zones[current_zone_index] != null and patrol_zones[current_zone_index].overlaps_body(player):
			return current_zone_index

	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null and patrol_zones[i].overlaps_body(player):
			return i
	return -1


# Descobre em qual Zona física a Nuvem está sobrevoando agora (mesmo durante perseguições)
func _get_cloud_physical_zone_index() -> int:
	# Se estiver patrulhando dentro da zona, a zona física é garantidamente a zona atual
	if current_state == CloudState.PATROLLING_ZONE:
		return current_zone_index

	# Se estiver em trânsito/perseguição e tocar em duas zonas na divisa, pega a que o centro está mais perto dentre as sobrepostas
	var best_overlap_index: int = -1
	var min_overlap_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null and patrol_zones[i].overlaps_area(self):
			var dist := global_position.distance_to(patrol_zones[i].global_position)
			if dist < min_overlap_dist:
				min_overlap_dist = dist
				best_overlap_index = i

	if best_overlap_index != -1:
		return best_overlap_index

	# Caso ela esteja passando numa fresta entre duas zonas, pega a zona cujo centro é mais próximo
	var closest_index: int = current_zone_index
	var min_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null:
			var dist := global_position.distance_to(patrol_zones[i].global_position)
			if dist < min_dist:
				min_dist = dist
				closest_index = i
	return closest_index


func _apply_debuff_on_contact() -> void:
	# Confere novamente se o jogador pode receber a Bolha
	if not _is_player_vulnerable():
		return

	if not player.has_method("activate_debuff"):
		return

	# Se não estava perseguindo, registra a zona física atual
	if current_state != CloudState.CHASING:
		var physical_zone := _get_cloud_physical_zone_index()

		if physical_zone != -1:
			chase_origin_zone_index = physical_zone

		if current_state == CloudState.PATROLLING_ZONE:
			stay_timer.paused = true

	# Aplica a Bolha
	player.activate_debuff()

	print("Nuvem: Aplicou Bolha de Desinformação!")

	# Encerra a perseguição e retorna à zona de origem
	_end_chase_and_return_to_origin()

# Função chamada pelo LevelController quando a fase acaba
func start_death_sequence() -> void:
	is_dying = true
	stop_cloud() # Função que já existe e desliga físicas e colisões da nuvem
	
	if animation != null:
		animation.play("idle")
	
	# Cria a animação de sumir (fade out) de 1.0 para 0.0 em 2 segundos
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)
	
# --- DEBUG TEMPORÁRIO PARA TESTES ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# TECLA 5: Simula o fim da fase para a Nuvem
		if event.keycode == KEY_5:
			print("DEBUG: Simulando vitória na Nuvem...")
			start_death_sequence()
