extends Area2D

# Máquina de Estados: define o que a Nuvem está fazendo neste exato momento
enum CloudState {
	PATROLLING_ZONE,      # Seguindo a rota (Path2D) da zona atual enquanto o tempo corre
	MOVING_TO_NEXT_ZONE,  # Viajando em linha reta para o início da rota da próxima zona
	CHASING,              # Perseguindo o jogador pelo mapa
	RETURNING_TO_ZONE     # Voltando fisicamente para a rota da zona após perder o aggro
}

enum ZoneCycleMode {
	LOOP,      # Z1 -> Z2 -> ... -> Zn -> Z1
	PING_PONG  # Z1 -> Z2 -> ... -> Zn -> ... -> Z2 -> Z1
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Controle de Zonas")
# Lista as Area2D das Zonas (Z1, Z2, Z3...) na cena da fase.
@export var patrol_zones: Array[Area2D] = []

# Define qual ciclo de troca de zonas seguir
@export var zone_cycle_mode: ZoneCycleMode = ZoneCycleMode.LOOP

# Índice da zona onde a Nuvem vai começar (0 = Z1, 1 = Z2, 2 = Z3...)
@export var start_zone_index: int = 0

# Sentido inicial da sequência: 1 para ir subindo (Z1 -> Z2 -> Z3) | -1 para ir descendo (Z3 -> Z2 -> Z1)
@export_enum("Crescente (Z1 -> Zn):1", "Decrescente (Zn -> Z1):-1") var start_zone_step: int = 1

# Opções de tempo (em segundos) que a Nuvem pode sortear ao chegar em uma zona
@export var stay_duration_options: Array[float] = [7.0, 10.0, 13.0]

@export_group("Movimentação e Patrulha")
@export var patrol_speed: float = 110.0          # Velocidade normal na rota e no retorno
@export var chase_speed: float = 140.0           # Velocidade durante a perseguição
@export var route_pause_duration: float = 1.0    # Tempo parada (1s) ao chegar no início ou fim da rota

@export_group("Referências")
# Referência ao nó do Jogador na fase
@export var player: CharacterBody2D = null

# --- VARIÁVEIS DE ESTADO INTERNO ---
var current_state: CloudState = CloudState.PATROLLING_ZONE

var current_zone_index: int = 0       # Qual zona da lista é a zona atual da Nuvem
var zone_step_direction: int = 1      # Controla o vai-e-volta da sequência (Z1 -> Z2 -> Z3 -> Z2 -> Z1)
var chase_origin_zone_index: int = 0  # Guarda em qual zona a perseguição começou

# Controle de progresso na rota (Path2D) da zona atual
var current_route_path: Path2D = null
var current_route_length: float = 0.0

var route_progress: float = 0.0       # Distância percorrida em pixels ao longo da rota atual
var route_dir: int = 1                # 1 = indo (início -> fim), -1 = voltando (fim -> início)
var route_pause_timer: float = 0.0    # Cronômetro regressivo para a pausa nas pontas da rota

# Controle de retorno e detecção de impaciência
var reset_timer_on_return: bool = false # true = sorteia novo tempo ao voltar (morte) | false = retoma tempo pausado
var was_player_in_safe_area: bool = false # Usado para detectar o exato momento em que o jogador sai de um abrigo

# --- CONTROLE DE ANIMAÇÃO ---
var last_position: Vector2

# --- REFERÊNCIAS AOS NÓS DA CENA ---
@onready var stay_timer: Timer = $TimerStay
@onready var animation: AnimatedSprite2D = $Animation
@onready var audio_aggro: AudioStreamPlayer2D = $AudioAggro

func _ready() -> void:
	if animation != null:
		animation.play("idle")
	
	stay_timer.one_shot = true
	stay_timer.timeout.connect(_on_stay_timer_timeout)

	body_entered.connect(_on_body_entered)

	if player != null:
		player.lives_changed.connect(_on_player_lives_changed)
		player.game_over.connect(stop_cloud)
		was_player_in_safe_area = player.is_in_safe_area

	# Posiciona a Nuvem no ponto inicial da rota da zona escolhida no Inspector
	if not patrol_zones.is_empty():
		current_zone_index = clampi(start_zone_index, 0, patrol_zones.size() - 1)
		zone_step_direction = start_zone_step
		_load_zone_route(current_zone_index, true)
		global_position = _get_target_route_position()
		_start_zone_patrol(true)
	else:
		push_warning("Nuvem: Nenhuma Zona foi adicionada na lista 'patrol_zones'!")
	
	last_position = global_position

func _physics_process(delta: float) -> void:
	if patrol_zones.is_empty():
		return

	# 1. VERIFICAÇÃO DE SEGURANÇA E DETECÇÃO DO JOGADOR
	_check_player_detection()

	# 2. EXECUÇÃO DO ESTADO ATUAL DA NUVEM
	match current_state:
		CloudState.PATROLLING_ZONE:
			_process_patrol_in_zone(delta)

		CloudState.MOVING_TO_NEXT_ZONE:
			_process_move_to_zone_route(delta, false)

		CloudState.CHASING:
			_process_chase(delta)

		CloudState.RETURNING_TO_ZONE:
			_process_move_to_zone_route(delta, true)
	
	# --- 3. LÓGICA DE ANIMAÇÃO ---
	var move_dir = global_position - last_position
	
	if move_dir.length() > 0.1:
		if abs(move_dir.x) > abs(move_dir.y):
			animation.play("right" if move_dir.x > 0 else "left")
		else:
			animation.play("down" if move_dir.y > 0 else "up")
	else:
		animation.play("idle")
			
	last_position = global_position


# ==============================================================================
# BLOCO 1: PATRULHA POR ROTA PERSONALIZADA (PATH2D) E TROCA DE ZONA
# ==============================================================================

# Busca o Path2D dentro da Zona especificada e prepara os dados da rota
func _load_zone_route(zone_index: int, reset_progress: bool) -> void:
	current_route_path = null
	current_route_length = 0.0
	
	var zone: Area2D = patrol_zones[zone_index]
	if zone != null:
		for child in zone.get_children():
			if child is Path2D and child.curve != null and child.curve.point_count >= 2:
				current_route_path = child
				current_route_length = child.curve.get_baked_length()
				break

	if current_route_path == null:
		push_warning("Nuvem: A Zona ", zone_index + 1, " não possui um nó filho Path2D com pelo menos 2 pontos!")

	if reset_progress:
		route_progress = 0.0
		route_dir = 1
		route_pause_timer = route_pause_duration

# Retorna a coordenada global exata do ponto atual na rota (ou centro da zona se não houver Path2D)
func _get_target_route_position() -> Vector2:
	if current_route_path != null and current_route_length > 0.0:
		var local_point: Vector2 = current_route_path.curve.sample_baked(route_progress)
		return current_route_path.to_global(local_point)
	
	return _get_zone_center(patrol_zones[current_zone_index])


# Inicia a patrulha quando a Nuvem chega na rota da zona
func _start_zone_patrol(roll_new_time: bool) -> void:
	current_state = CloudState.PATROLLING_ZONE
	_load_zone_route(current_zone_index, roll_new_time)

	if roll_new_time or stay_timer.is_stopped() or stay_timer.time_left <= 0.0:
		var chosen_time: float = stay_duration_options.pick_random()
		stay_timer.paused = false
		stay_timer.start(chosen_time)
		print("Nuvem: Patrulhando rota da Zona ", current_zone_index + 1, " por ", chosen_time, "s.")
	else:
		stay_timer.paused = false
		print("Nuvem: Retomou rota na Zona ", current_zone_index + 1, ". Tempo restante: ", snapped(stay_timer.time_left, 0.1), "s.")

# Move a Nuvem ao longo do Path2D da zona, parando sempre que chega no início ou no fim da rota
func _process_patrol_in_zone(delta: float) -> void:
	if current_route_path == null or current_route_length <= 0.0:
		return

	# Se estiver cumprindo a pausa nas pontas da rota, apenas desconta o relógio
	if route_pause_timer > 0.0:
		route_pause_timer -= delta
		return

	# Avança ao longo da curva da rota
	route_progress += patrol_speed * route_dir * delta

	# Chegou no FINAL da rota: inverte a direção IMEDIATAMENTE (sem pausa)
	if route_progress >= current_route_length:
		route_progress = current_route_length
		route_dir = -1
	# Chegou no INÍCIO da rota (Ponto 0): inicia a pausa e inverte para ir
	elif route_progress <= 0.0:
		route_progress = 0.0
		route_pause_timer = route_pause_duration
		route_dir = 1

	global_position = _get_target_route_position()

# Roda automaticamente quando o cronômetro de permanência da zona chega a zero
func _on_stay_timer_timeout() -> void:
	if current_state != CloudState.PATROLLING_ZONE:
		return

	if patrol_zones.size() <= 1:
		_start_zone_patrol(true)
		return

	var next_index: int = current_zone_index

	match zone_cycle_mode:
		ZoneCycleMode.LOOP:
			# Cicla continuamente: Z1 -> Z2 -> ... -> Zn -> Z1 (ou no sentido inverso se start_zone_step = -1)
			next_index = posmod(current_zone_index + zone_step_direction, patrol_zones.size())

		ZoneCycleMode.PING_PONG:
			# Efeito pêndulo: Z1 -> Z2 -> ... -> Zn -> ... -> Z2 -> Z1
			next_index = current_zone_index + zone_step_direction
			if next_index >= patrol_zones.size():
				zone_step_direction = -1
				next_index = current_zone_index + zone_step_direction
			elif next_index < 0:
				zone_step_direction = 1
				next_index = current_zone_index + zone_step_direction

	current_zone_index = next_index
	_load_zone_route(current_zone_index, true)
	current_state = CloudState.MOVING_TO_NEXT_ZONE
	print("Nuvem: Tempo esgotado! Viajando para a Zona ", current_zone_index + 1)

# Move a Nuvem em linha reta (atravessando paredes) até o ponto de entrada/retorno da rota da zona alvo
func _process_move_to_zone_route(delta: float, is_returning_from_chase: bool) -> void:
	var target_point: Vector2 = _get_target_route_position()
	global_position = global_position.move_toward(target_point, patrol_speed * delta)

	if global_position.distance_to(target_point) <= 4.0:
		global_position = target_point
		if is_returning_from_chase:
			_start_zone_patrol(reset_timer_on_return)
		else:
			_start_zone_patrol(true)

# ==============================================================================
# BLOCO 2: DETECÇÃO DE ZONA, PERSEGUIÇÃO E PUNIÇÃO POR IMPACIÊNCIA
# ==============================================================================

func _check_player_detection() -> void:
	if Engine.get_physics_frames() <= 1 or player == null:
		return

	var just_exited_safe_area: bool = was_player_in_safe_area and not player.is_in_safe_area
	was_player_in_safe_area = player.is_in_safe_area

	if not _is_player_vulnerable():
		if current_state == CloudState.CHASING:
			print("Nuvem: Jogador está protegido! Encerrando perseguição.")
			_end_chase_and_return_to_origin()
		return

	if overlaps_body(player):
		_apply_debuff_on_contact()
		return

	if current_state == CloudState.CHASING:
		return

	var player_zone: int = _get_player_zone_index()
	var cloud_physical_zone: int = _get_cloud_physical_zone_index()

	# Punição por Impaciência: Saiu do abrigo enquanto a Nuvem ainda está na mesma zona
	if just_exited_safe_area and player_zone != -1 and player_zone == cloud_physical_zone:
		print("Nuvem: Punição por Impaciência! Jogador saiu do abrigo na Zona ", player_zone + 1)
		current_zone_index = player_zone
		chase_origin_zone_index = player_zone
		_load_zone_route(current_zone_index, false)
		var new_time: float = stay_duration_options.pick_random()
		stay_timer.start(new_time)
		stay_timer.paused = true
		current_state = CloudState.CHASING
		audio_aggro.play()
		return

	# Início Normal de Perseguição: Jogador vulnerável está na mesma zona física da Nuvem
	if player_zone != -1 and player_zone == cloud_physical_zone:
		print("Nuvem: Jogador detectado na Zona ", player_zone + 1, "! Iniciando perseguição.")
		current_zone_index = player_zone
		chase_origin_zone_index = player_zone
		if current_state == CloudState.PATROLLING_ZONE:
			stay_timer.paused = true
		current_state = CloudState.CHASING
		audio_aggro.play()

func _process_chase(delta: float) -> void:
	if player == null:
		return

	global_position = global_position.move_toward(
		player.global_position,
		chase_speed * delta
	)

func stop_cloud() -> void:
	stay_timer.stop()
	set_physics_process(false)
	set_deferred("monitoring", false)
	audio_aggro.stop() # CORTA O ÁUDIO AO DAR GAME OVER OU GANHAR

func _on_body_entered(body: Node2D) -> void:
	if body != player or not _is_player_vulnerable():
		return

	_apply_debuff_on_contact()

func _end_chase_and_return_to_origin() -> void:
	current_zone_index = chase_origin_zone_index
	reset_timer_on_return = stay_timer.is_stopped() or (stay_timer.time_left <= 0.0)
	_load_zone_route(current_zone_index, reset_timer_on_return)
	current_state = CloudState.RETURNING_TO_ZONE
	audio_aggro.stop() # CORTA O ÁUDIO QUANDO A NUVEM DESISTE DA PERSEGUIÇÃO

func _on_player_lives_changed(lives_left: int) -> void:
	if lives_left <= 0:
		stop_cloud()
		return

	if current_state != CloudState.CHASING:
		return

	stay_timer.stop()

	var zone_at_death: int = _get_cloud_physical_zone_index()
	if zone_at_death != -1:
		current_zone_index = zone_at_death

	reset_timer_on_return = true
	_load_zone_route(current_zone_index, true)
	current_state = CloudState.RETURNING_TO_ZONE
	audio_aggro.stop() # CORTA O ÁUDIO QUANDO O JOGADOR TOMA DANO E RENASCE NO CHECKPOINT
	print("Nuvem: Jogador perdeu vida! Retornando para a rota da Zona ", current_zone_index + 1)

# ==============================================================================
# BLOCO 3: FUNÇÕES AUXILIARES DE CONSULTA
# ==============================================================================

func _get_zone_center(zone: Area2D) -> Vector2:
	if zone == null:
		return global_position
	for child in zone.get_children():
		if child is CollisionShape2D:
			return child.global_position
		elif child is CollisionPolygon2D and child.polygon.size() > 0:
			var min_p: Vector2 = child.polygon[0]
			var max_p: Vector2 = child.polygon[0]
			for p in child.polygon:
				min_p = min_p.min(p)
				max_p = max_p.max(p)
			return child.to_global((min_p + max_p) * 0.5)
	return zone.global_position

func _is_player_vulnerable() -> bool:
	if player == null or player.current_lives <= 0:
		return false
	if player.is_in_safe_area:
		return false
	if player.has_method("can_be_detected_by_cloud"):
		return player.can_be_detected_by_cloud()
	return true

func _get_player_zone_index() -> int:
	if current_zone_index >= 0 and current_zone_index < patrol_zones.size():
		if patrol_zones[current_zone_index] != null and patrol_zones[current_zone_index].overlaps_body(player):
			return current_zone_index

	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null and patrol_zones[i].overlaps_body(player):
			return i
	return -1

func _get_cloud_physical_zone_index() -> int:
	if current_state == CloudState.PATROLLING_ZONE:
		return current_zone_index

	var best_overlap_index: int = -1
	var min_overlap_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null and patrol_zones[i].overlaps_area(self):
			var dist := global_position.distance_to(_get_zone_center(patrol_zones[i]))
			if dist < min_overlap_dist:
				min_overlap_dist = dist
				best_overlap_index = i

	if best_overlap_index != -1:
		return best_overlap_index

	var closest_index: int = current_zone_index
	var min_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null:
			var dist := global_position.distance_to(_get_zone_center(patrol_zones[i]))
			if dist < min_dist:
				min_dist = dist
				closest_index = i
	return closest_index

func _apply_debuff_on_contact() -> void:
	if not _is_player_vulnerable():
		return

	if not player.has_method("activate_debuff"):
		return

	if current_state != CloudState.CHASING:
		var physical_zone := _get_cloud_physical_zone_index()
		if physical_zone != -1:
			chase_origin_zone_index = physical_zone

		if current_state == CloudState.PATROLLING_ZONE:
			stay_timer.paused = true

	player.activate_debuff()
	print("Nuvem: Aplicou Bolha de Desinformação!")
	_end_chase_and_return_to_origin()

func start_death_sequence() -> void:
	stop_cloud()
	
	if animation != null:
		animation.play("idle")
	
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)

# --- DEBUG TEMPORÁRIO PARA TESTES ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_5:
			print("DEBUG: Simulando vitória na Nuvem...")
			start_death_sequence()
