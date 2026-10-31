extends Node2D

# --- CONFIGURAÇÕES NO INSPECTOR ---
# Arrastar o arquivo VaccineComponent.tscn para cá no Inspector
@export var vaccine_component_scene: PackedScene

# Quantos componentes o jogador precisa entregar na Tenda para vencer esta fase? (2? 3? 4?)
@export var total_components_to_win: int = 2

# Arrastar o nó do Player da cena para cá no Inspector
@export var player: CharacterBody2D

# Arrastar a "pasta" onde estão os Path2D dos vírus para cá
@export var pathogens_container: Node2D

# Para controlar quando apagar a luz
@export var darkness_modulate: CanvasModulate

# Tempo total da fase em segundos (ex: 180 segundos = 3 minutos)
@export var phase_time_limit: float = 180.0

# Nuvem
@export var disinformation_cloud: Area2D

# --- VARIÁVEIS DE ESTADO DA FASE ---
var delivered_count: int = 0
var time_left: float = 0.0
var timer_active: bool = true

func _ready():
	# Pausa sem congelar o nó
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		if child.process_mode == Node.PROCESS_MODE_INHERIT:
			child.process_mode = Node.PROCESS_MODE_PAUSABLE
	
	if player == null:
		push_warning("LevelController: O nó do Player não foi atribuído no Inspector!")
		return

	if darkness_modulate != null:
		darkness_modulate.color = Color(0.05, 0.05, 0.08) # Define a cor de breu (quase 100% preto)
		darkness_modulate.visible = false

	time_left = phase_time_limit

	# 1. Conecta os sinais de inventário e vida do Player
	player.component_dropped.connect(_on_player_component_dropped)
	player.component_delivered.connect(_on_player_component_delivered)
	player.debuff_state_changed.connect(_on_player_debuff_state_changed)
	player.game_over.connect(_on_player_game_over)

	# 2. Conecta o sinal da Bolha de Desinformação a todos os vírus da fase
	_connect_pathogens_to_debuff()
	
func _process(delta: float) -> void:
	# Se o jogo estiver pausado, interrompe imediatamente o cronômetro da fase
	if get_tree().paused:
		return
	
	if not timer_active:
		return

	if time_left > 0.0:
		time_left -= delta
		# Exemplo no terminal (mandar isso depois pro HUD na tela)
		# print("Tempo restante: ", snapped(time_left, 1.0))
		
		if time_left <= 0.0:
			time_left = 0.0
			_on_phase_time_up()

# --- CONEXÃO AUTOMÁTICA DOS VÍRUS ---
func _connect_pathogens_to_debuff():
	if pathogens_container == null:
		return

	# Procura dentro da pasta de patógenos todos os nós que têm a função do vírus
	for child in pathogens_container.find_children("*", "Area2D", true, false):
		if child.has_method("on_player_debuff_changed"):
			player.debuff_state_changed.connect(child.on_player_debuff_changed)

# --- RESPOSTAS AOS SINAIS DO JOGADOR ---
# Roda quando o jogador toma dano carregando um componente
func _on_player_component_dropped(component_type: String, drop_position: Vector2):
	if vaccine_component_scene == null:
		push_warning("LevelController: Cena VaccineComponent não atribuída no Inspector!")
		return

	# Cria a vacina física na memória
	var dropped_item = vaccine_component_scene.instantiate()

	# Passa o nome do componente que o jogador deixou cair e a posição exata
	dropped_item.component_type = component_type
	dropped_item.global_position = drop_position

	dropped_item.process_mode = Node.PROCESS_MODE_PAUSABLE

	# Usa call_deferred para adicionar o objeto na cena com segurança durante uma colisão física
	call_deferred("add_child", dropped_item)
	print("Fase: Componente '", component_type, "' criado no chão em ", drop_position)

# Roda quando o jogador pisa na Tenda de Contenção com um componente
func _on_player_component_delivered(component_type: String):
	delivered_count += 1
	print("Fase: Progresso de entrega: ", delivered_count, "/", total_components_to_win)

	if delivered_count >= total_components_to_win:
		_on_level_won()

# Roda quando a Bolha de Desinformação começa ou termina
func _on_player_debuff_state_changed(is_active: bool) -> void:
	# Liga ou desliga a escuridão na fase inteira
	if darkness_modulate != null:
		darkness_modulate.visible = is_active
	print("Fase: Redução de visão da Bolha alterada para: ", is_active)

# Roda quando as vidas do jogador chegam a zero
func _on_player_game_over():
	verify_final("Fase: Fim de jogo! Exibir tela de derrota.")
	# DEPOIS COLOCAR tela derrota

# Roda quando todos os componentes da fase foram entregues
func _on_level_won():
	# Congela o player e os cronômetros imediatamente
	verify_final("Fase: VITÓRIA! Iniciando limpeza dos inimigos...")
	
	# 1. Avisa TODOS os vírus do mapa para sumirem
	get_tree().call_group("virus", "start_death_sequence")
	
	# 2. Avisa a Nuvem para sumir (verifica se ela foi colocada na fase)
	if disinformation_cloud != null and disinformation_cloud.has_method("start_death_sequence"):
		disinformation_cloud.start_death_sequence()
	
	# 3. Espera exatamente os 2 segundos do fade-out
	await get_tree().create_timer(2.0).timeout
	
	# 4. Sobe a tela de Win
	print("Animação dos inimigos concluída! Subindo tela de vitória.")
	# DEPOIS COLOCAR tela vitoria aqui (ex: win_screen.visible = true)
	
# Roda quando o cronômetro da fase chega a zero (Derrota por tempo)
func _on_phase_time_up() -> void:
	verify_final("Fase: O tempo esgotou! GAME OVER por cronômetro.")

# --- SISTEMA DE PAUSE ---
# A Godot chama essa função automaticamente sempre que apertar um botão
func _unhandled_input(event: InputEvent):
	# Ouve se o botão apertado foi o de pause
	if event.is_action_pressed("pause"):
		toggle_pause()

# Função que liga e desliga o pause
func toggle_pause():
	if not timer_active: return
	
	# Inverte o estado atual (se estava rodando, pausa; se estava pausado, volta a rodar)
	var is_now_paused = not get_tree().paused
	get_tree().paused = is_now_paused
	
	if is_now_paused:
		print("Fase: Jogo PAUSADO.")
		# DEPOIS COLOCAR tela pause
	else:
		print("Fase: Jogo RETOMADO.")
		# DEPOIS TIRAR tela pause

# Centraliza o encerramento da partida (congela Player, Nuvem, Vírus e Cronômetro)
func verify_final(msg: String) -> void:
	if not timer_active:
		return # Evita rodar duas vezes

	timer_active = false
	print(msg)

	# 1. Para o jogador e limpa os efeitos temporários
	if player != null and player.has_method("stop_player"):
		player.stop_player()

	# 2. Para a Nuvem de Desinformação
	if disinformation_cloud != null and disinformation_cloud.has_method("stop_cloud"):
		disinformation_cloud.stop_cloud()

	# 3. Para todos os vírus da fase
	if pathogens_container != null:
		for child in pathogens_container.find_children("*", "Area2D", true, false):
			child.set_physics_process(false)
