extends Area2D

# Máquina de estados que define o comportamento atual da Nuvem
enum CloudState {
	PATROLLING_ZONE,      # Seguindo a rota (Path2D) da zona atual enquanto o tempo corre
	MOVING_TO_NEXT_ZONE,  # Viajando em linha reta para o início da rota da próxima zona
	CHASING,              # Perseguindo o jogador pelo mapa
	RETURNING_TO_ZONE     # Retornando para a rota da zona após encerrar a perseguição
}

enum ZoneCycleMode {
	LOOP,      # Z1 -> Z2 -> ... -> Zn -> Z1
	PING_PONG  # Z1 -> Z2 -> ... -> Zn -> ... -> Z2 -> Z1
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Controle de Zonas")
# Lista de Area2D das zonas da fase (Z1, Z2, Z3, Z4...)
@export var patrol_zones: Array[Area2D] = []

# Modo de progressão entre as zonas cadastradas
@export var zone_cycle_mode: ZoneCycleMode = ZoneCycleMode.LOOP

# Índice da zona inicial (0 = Z1, 1 = Z2, 2 = Z3...)
@export var start_zone_index: int = 0

# Sentido inicial da sequência: 1 para crescente (Z1 -> Zn) | -1 para decrescente (Zn -> Z1)
@export_enum("Crescente (Z1 -> Zn):1", "Decrescente (Zn -> Z1):-1") var start_zone_step: int = 1

# Tempos possíveis (em segundos) sorteados individualmente por esta Nuvem em cada zona
@export var stay_duration_options: Array[float] = [7.0, 9.0, 11.0]

@export_group("Movimentação e Patrulha")
@export var patrol_speed: float = 110.0          # Velocidade na patrulha, troca de zona e retorno
@export var chase_speed: float = 140.0           # Velocidade durante a perseguição ao jogador
@export var route_pause_duration: float = 1.0    # Tempo parada ao chegar ao início da rota (ponto 0)

@export_group("Referências")
@export var player: CharacterBody2D = null

# --- VARIÁVEIS DE ESTADO INTERNO ---
var current_state: CloudState = CloudState.PATROLLING_ZONE

var current_zone_index: int = 0       # Índice da zona atualmente reservada por esta Nuvem
var zone_step_direction: int = 1      # Sentido atual de navegação entre zonas (1 ou -1)
var chase_origin_zone_index: int = 0  # Zona de retorno caso a perseguição termine normalmente
var _has_reserved_zone: bool = false  # Impede conflito de reserva antes do _ready() concluir
var _pending_zone_change: bool = false # Libera a reserva durante trocas simultâneas no mesmo frame

# Dados da rota (Path2D) da zona ativa
var current_route_path: Path2D = null
var current_route_length: float = 0.0

var route_progress: float = 0.0       # Distância percorrida (em pixels) ao longo do Path2D atual
var route_dir: int = 1                # 1 = início -> fim | -1 = fim -> início
var route_pause_timer: float = 0.0    # Cronômetro regressivo da pausa no ponto inicial da rota

# Controle de retorno e detecção de saída precoce de abrigos
var reset_timer_on_return: bool = false     # true = sorteia novo tempo ao voltar | false = retoma tempo pausado
var was_player_in_safe_area: bool = false   # Estado do frame anterior para detectar saída imediata de abrigo

# Última posição registrada para calcular a direção da animação
var last_position: Vector2

# --- REFERÊNCIAS AOS NÓS DA CENA ---
@onready var stay_timer: Timer = $TimerStay
@onready var animation: AnimatedSprite2D = $Animation
@onready var audio_aggro: AudioStreamPlayer2D = $AudioAggro


func _ready() -> void:
	# Garante que todas as nuvens participem do grupo usado pelo LevelController e pela reserva de zonas
	add_to_group("cloud")

	if animation != null:
		animation.play("idle")

	stay_timer.one_shot = true
	stay_timer.timeout.connect(_on_stay_timer_timeout)
	body_entered.connect(_on_body_entered)

	if player != null:
		player.lives_changed.connect(_on_player_lives_changed)
		player.game_over.connect(stop_cloud)
		was_player_in_safe_area = player.is_in_safe_area

	# Reserva a zona inicial (realocando automaticamente se outra Nuvem já ocupou o mesmo índice)
	if not patrol_zones.is_empty():
		var desired_index: int = clampi(start_zone_index, 0, patrol_zones.size() - 1)
		zone_step_direction = start_zone_step

		if _is_zone_occupied_by_other(patrol_zones[desired_index]):
			var free_index: int = _find_next_free_zone_index(desired_index, false)
			if free_index != -1:
				push_warning("Nuvem '%s': Zona inicial %d já ocupada! Realocada para a Zona %d." % [name, desired_index + 1, free_index + 1])
				desired_index = free_index
			else:
				push_warning("Nuvem '%s': Não há zonas livres disponíveis para realocação!" % name)

		current_zone_index = desired_index
		chase_origin_zone_index = desired_index
		_has_reserved_zone = true

		_load_zone_route(current_zone_index, true)
		global_position = _get_target_route_position()
		_start_zone_patrol(true)
	else:
		push_warning("Nuvem: Nenhuma Zona foi adicionada na lista 'patrol_zones'!")

	last_position = global_position


func _physics_process(delta: float) -> void:
	if patrol_zones.is_empty():
		return

	# 1. Atualiza detecção do jogador e transições de perseguição
	_check_player_detection()

	# 2. Executa a movimentação conforme o estado atual
	match current_state:
		CloudState.PATROLLING_ZONE:
			_process_patrol_in_zone(delta)
		CloudState.MOVING_TO_NEXT_ZONE:
			_process_move_to_zone_route(delta, false)
		CloudState.CHASING:
			_process_chase(delta)
		CloudState.RETURNING_TO_ZONE:
			_process_move_to_zone_route(delta, true)

	# 3. Atualiza a animação direcional com base no deslocamento real do frame
	if animation != null:
		var move_dir: Vector2 = global_position - last_position
		if move_dir.length() > 0.1:
			if absf(move_dir.x) > absf(move_dir.y):
				animation.play("right" if move_dir.x > 0.0 else "left")
			else:
				animation.play("down" if move_dir.y > 0.0 else "up")
		else:
			animation.play("idle")

	last_position = global_position


# Retorna a referência real da Area2D reservada por esta Nuvem para evitar sobreposição na patrulha
func get_reserved_zone() -> Area2D:
	if not _has_reserved_zone or _pending_zone_change:
		return null
	if current_zone_index >= 0 and current_zone_index < patrol_zones.size():
		return patrol_zones[current_zone_index]
	return null


# Paralisa completamente a Nuvem (usado em Game Over ou vitória)
func stop_cloud() -> void:
	_pending_zone_change = false
	stay_timer.stop()
	set_physics_process(false)
	set_deferred("monitoring", false)
	audio_aggro.stop()


# Executa o desaparecimento suave da Nuvem ao concluir a fase (chamado via grupo "cloud")
func start_death_sequence() -> void:
	stop_cloud()

	if animation != null:
		animation.play("idle")

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)


# ==============================================================================
# BLOCO 1: PATRULHA POR ROTA PERSONALIZADA (PATH2D) E TROCA DE ZONA
# ==============================================================================

# Busca o primeiro Path2D válido dentro da zona informada e carrega o comprimento da rota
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


# Retorna a posição global correspondente ao progresso atual na rota (ou o centro da zona como fallback)
func _get_target_route_position() -> Vector2:
	if current_route_path != null and current_route_length > 0.0:
		var local_point: Vector2 = current_route_path.curve.sample_baked(route_progress)
		return current_route_path.to_global(local_point)

	return _get_zone_center(patrol_zones[current_zone_index])


# Inicia ou retoma a patrulha na zona atual
func _start_zone_patrol(roll_new_time: bool) -> void:
	current_state = CloudState.PATROLLING_ZONE
	_load_zone_route(current_zone_index, roll_new_time)

	if roll_new_time or stay_timer.is_stopped() or stay_timer.time_left <= 0.0:
		var chosen_time: float = stay_duration_options.pick_random()
		stay_timer.paused = false
		stay_timer.start(chosen_time)
		print(name, ": Patrulhando rota da Zona ", current_zone_index + 1, " por ", chosen_time, "s.")
	else:
		stay_timer.paused = false
		print(name, ": Retomou rota na Zona ", current_zone_index + 1, ". Tempo restante: ", snapped(stay_timer.time_left, 0.1), "s.")


# Move a Nuvem ao longo do Path2D da zona, fazendo pausa apenas ao retornar ao ponto inicial (0)
func _process_patrol_in_zone(delta: float) -> void:
	if current_route_path == null or current_route_length <= 0.0:
		return

	# Aguarda o término da pausa no início da rota antes de retomar o deslocamento
	if route_pause_timer > 0.0:
		route_pause_timer -= delta
		return

	route_progress += patrol_speed * route_dir * delta

	# Ao atingir o final da rota, inverte imediatamente sem pausar
	if route_progress >= current_route_length:
		route_progress = current_route_length
		route_dir = -1
	# Ao voltar ao início da rota (ponto 0), aplica a pausa e inverte novamente
	elif route_progress <= 0.0:
		route_progress = 0.0
		route_pause_timer = route_pause_duration
		route_dir = 1

	global_position = _get_target_route_position()


# Marca a saída da zona atual e adia a escolha do destino para resolver timers simultâneos juntos
func _on_stay_timer_timeout() -> void:
	if current_state != CloudState.PATROLLING_ZONE:
		return

	_pending_zone_change = true
	call_deferred("_resolve_zone_change")


# Escolhe a próxima zona livre depois que todas as Nuvens com timer expirado neste frame já liberaram as suas
func _resolve_zone_change() -> void:
	if not _pending_zone_change:
		return

	_pending_zone_change = false
	if current_state != CloudState.PATROLLING_ZONE:
		return

	var next_index: int = _find_next_free_zone_index(current_zone_index, true)
	if next_index == -1:
		# Se não há próxima zona livre na sequência, permanece na atual (ou migra se ela foi tomada)
		if _is_zone_occupied_by_other(patrol_zones[current_zone_index]):
			next_index = _find_closest_free_zone_index(current_zone_index)
		else:
			_start_zone_patrol(true)
			return

	current_zone_index = next_index
	chase_origin_zone_index = next_index
	_load_zone_route(current_zone_index, true)
	current_state = CloudState.MOVING_TO_NEXT_ZONE
	print(name, ": Tempo esgotado! Viajando para a Zona ", current_zone_index + 1)


# Desloca a Nuvem em linha reta até o ponto alvo da rota da zona de destino
func _process_move_to_zone_route(delta: float, is_returning_from_chase: bool) -> void:
	var target_point: Vector2 = _get_target_route_position()
	global_position = global_position.move_toward(target_point, patrol_speed * delta)

	if global_position.distance_to(target_point) <= 4.0:
		global_position = target_point
		var should_roll_new_time: bool = reset_timer_on_return if is_returning_from_chase else true
		_start_zone_patrol(should_roll_new_time)


# ==============================================================================
# BLOCO 2: DETECÇÃO DE ZONA, PERSEGUIÇÃO E PUNIÇÃO POR IMPACIÊNCIA
# ==============================================================================

# Avalia vulnerabilidade do jogador, contato direto e entrada em perseguição (inclusive em trânsito)
func _check_player_detection() -> void:
	# Ignora o primeiro frame físico para permitir que as áreas de abrigo inicializem suas sobreposições
	if Engine.get_physics_frames() <= 1 or player == null:
		return

	var just_exited_safe_area: bool = was_player_in_safe_area and not player.is_in_safe_area
	was_player_in_safe_area = player.is_in_safe_area

	if not _is_player_vulnerable():
		if current_state == CloudState.CHASING:
			print(name, ": Jogador está protegido! Encerrando perseguição.")
			_end_chase_and_return_to_origin()
		return

	if overlaps_body(player):
		_apply_debuff_on_contact()
		return

	if current_state == CloudState.CHASING:
		return

	var player_zone: int = _get_player_zone_index()
	var cloud_physical_zone: int = _get_cloud_physical_zone_index()
	if player_zone == -1 or player_zone != cloud_physical_zone:
		return

	# Só assume a zona física do encontro se ela não estiver reservada por outra Nuvem
	var is_zone_occupied: bool = _is_zone_occupied_by_other(patrol_zones[player_zone])
	if not is_zone_occupied:
		current_zone_index = player_zone
		chase_origin_zone_index = player_zone
	else:
		chase_origin_zone_index = current_zone_index

	# Punição por Impaciência: jogador saiu do abrigo enquanto a Nuvem ainda está na mesma zona
	if just_exited_safe_area:
		print(name, ": Punição por Impaciência! Jogador saiu do abrigo na Zona ", player_zone + 1)
		if not is_zone_occupied:
			_load_zone_route(current_zone_index, false)
		var new_time: float = stay_duration_options.pick_random()
		stay_timer.start(new_time)
		stay_timer.paused = true
	else:
		# Início normal de perseguição: jogador vulnerável na mesma zona física da Nuvem
		print(name, ": Jogador detectado na Zona ", player_zone + 1, "! Iniciando perseguição.")
		if current_state == CloudState.PATROLLING_ZONE:
			stay_timer.paused = true

	current_state = CloudState.CHASING
	audio_aggro.play()


# Persegue diretamente a posição atual do jogador
func _process_chase(delta: float) -> void:
	if player == null:
		return

	global_position = global_position.move_toward(player.global_position, chase_speed * delta)


# Reage imediatamente à entrada do corpo do jogador na área de colisão da Nuvem
func _on_body_entered(body: Node2D) -> void:
	if body != player or not _is_player_vulnerable():
		return

	_apply_debuff_on_contact()


# Encerra a perseguição, silencia o aggro e retorna para a zona reservada livre
func _end_chase_and_return_to_origin() -> void:
	current_zone_index = _find_closest_free_zone_index(chase_origin_zone_index)
	chase_origin_zone_index = current_zone_index
	reset_timer_on_return = stay_timer.is_stopped() or (stay_timer.time_left <= 0.0)
	_load_zone_route(current_zone_index, reset_timer_on_return)
	current_state = CloudState.RETURNING_TO_ZONE
	audio_aggro.stop()


# Reage à perda de vida do jogador, retornando para a zona livre mais próxima sem invadir outra Nuvem
func _on_player_lives_changed(lives_left: int) -> void:
	if lives_left <= 0:
		stop_cloud()
		return

	if current_state != CloudState.CHASING:
		return

	stay_timer.stop()

	var zone_at_death: int = _get_cloud_physical_zone_index()
	current_zone_index = _find_closest_free_zone_index(zone_at_death)
	chase_origin_zone_index = current_zone_index

	reset_timer_on_return = true
	_load_zone_route(current_zone_index, true)
	current_state = CloudState.RETURNING_TO_ZONE
	audio_aggro.stop()
	print(name, ": Jogador perdeu vida! Retornando para a rota da Zona ", current_zone_index + 1)


# Aplica a Bolha de Desinformação ao jogador e retorna a Nuvem à sua rota reservada
func _apply_debuff_on_contact() -> void:
	if not _is_player_vulnerable() or not player.has_method("activate_debuff"):
		return

	if current_state != CloudState.CHASING:
		var physical_zone: int = _get_cloud_physical_zone_index()
		if physical_zone != -1 and not _is_zone_occupied_by_other(patrol_zones[physical_zone]):
			current_zone_index = physical_zone
			chase_origin_zone_index = physical_zone
		else:
			chase_origin_zone_index = current_zone_index

		if current_state == CloudState.PATROLLING_ZONE:
			stay_timer.paused = true

	player.activate_debuff()
	print(name, ": Aplicou Bolha de Desinformação!")
	_end_chase_and_return_to_origin()


# ==============================================================================
# BLOCO 3: RESERVA DE ZONAS E FUNÇÕES AUXILIARES DE CONSULTA
# ==============================================================================

# Verifica se a Area2D informada já está reservada por outra Nuvem ativa na cena
func _is_zone_occupied_by_other(zone: Area2D) -> bool:
	if zone == null:
		return false

	for other in get_tree().get_nodes_in_group("cloud"):
		if other == self or not is_instance_valid(other):
			continue
		if other.has_method("get_reserved_zone") and other.get_reserved_zone() == zone:
			return true

	return false


# Busca o próximo índice de zona livre respeitando o modo LOOP ou PING_PONG sem risco de loop infinito
func _find_next_free_zone_index(from_index: int, update_step_direction: bool) -> int:
	var zone_count: int = patrol_zones.size()
	if zone_count <= 1:
		return -1

	var candidate: int = from_index
	var step_dir: int = zone_step_direction
	var max_attempts: int = zone_count * 2

	for _i in range(max_attempts):
		match zone_cycle_mode:
			ZoneCycleMode.LOOP:
				candidate = posmod(candidate + step_dir, zone_count)
			ZoneCycleMode.PING_PONG:
				candidate += step_dir
				if candidate >= zone_count:
					step_dir = -1
					candidate = zone_count - 2
				elif candidate < 0:
					step_dir = 1
					candidate = 1

		if candidate == from_index:
			continue

		var zone: Area2D = patrol_zones[candidate]
		if zone != null and not _is_zone_occupied_by_other(zone):
			if update_step_direction:
				zone_step_direction = step_dir
			return candidate

	return -1


# Retorna a zona livre mais próxima da Nuvem (priorizando preferred_index caso esteja livre)
func _find_closest_free_zone_index(preferred_index: int) -> int:
	if preferred_index >= 0 and preferred_index < patrol_zones.size():
		var preferred_zone: Area2D = patrol_zones[preferred_index]
		if preferred_zone != null and not _is_zone_occupied_by_other(preferred_zone):
			return preferred_index

	var closest_free_index: int = -1
	var min_dist: float = INF
	for i in range(patrol_zones.size()):
		var zone: Area2D = patrol_zones[i]
		if zone != null and not _is_zone_occupied_by_other(zone):
			var dist: float = global_position.distance_to(_get_zone_center(zone))
			if dist < min_dist:
				min_dist = dist
				closest_free_index = i

	if closest_free_index != -1:
		return closest_free_index

	return current_zone_index


# Calcula o ponto central global de uma zona a partir de sua colisão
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


# Verifica se o jogador pode ser detectado ou atingido pela Nuvem
func _is_player_vulnerable() -> bool:
	if player == null or player.current_lives <= 0 or player.is_in_safe_area:
		return false

	if player.has_method("can_be_detected_by_cloud"):
		return player.can_be_detected_by_cloud()

	return true


# Retorna o índice da zona em que o jogador está no momento (-1 se fora de todas)
func _get_player_zone_index() -> int:
	# Prioriza a zona atual da Nuvem para resolver casos de sobreposição entre zonas adjacentes
	if current_zone_index >= 0 and current_zone_index < patrol_zones.size():
		if patrol_zones[current_zone_index] != null and patrol_zones[current_zone_index].overlaps_body(player):
			return current_zone_index

	for i in range(patrol_zones.size()):
		if i == current_zone_index:
			continue
		if patrol_zones[i] != null and patrol_zones[i].overlaps_body(player):
			return i

	return -1


# Determina a zona física atual da Nuvem por sobreposição (ou pela menor distância como fallback)
func _get_cloud_physical_zone_index() -> int:
	if current_state == CloudState.PATROLLING_ZONE:
		return current_zone_index

	var best_overlap_index: int = -1
	var min_overlap_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null and patrol_zones[i].overlaps_area(self):
			var dist: float = global_position.distance_to(_get_zone_center(patrol_zones[i]))
			if dist < min_overlap_dist:
				min_overlap_dist = dist
				best_overlap_index = i

	if best_overlap_index != -1:
		return best_overlap_index

	# Fallback por proximidade caso a Nuvem esteja momentaneamente em um corredor fora das áreas
	var closest_index: int = current_zone_index
	var min_dist: float = INF
	for i in range(patrol_zones.size()):
		if patrol_zones[i] != null:
			var dist: float = global_position.distance_to(_get_zone_center(patrol_zones[i]))
			if dist < min_dist:
				min_dist = dist
				closest_index = i

	return closest_index
