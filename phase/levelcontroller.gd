extends Node2D

# --- SINAIS PARA O HUD ---
signal time_updated(time_left: float)
signal objectives_updated(delivered_syringes: int, required_syringes: int, delivered_ampoules: int, required_ampoules: int)

# --- REFERÊNCIAS DE INTERFACE ---
@export var game_over_screen: CanvasLayer
@export var victory_screen: CanvasLayer
@export var wing_id: String = "bcg"
@export var pause_menu: CanvasLayer

# --- CENAS DE ITENS DERRUBADOS ---
@export var syringe_scene: PackedScene
@export var ampoule_scene: PackedScene

@export_group("Objetivos da Fase")
@export var required_syringes: int = 1
@export var required_ampoules: int = 3

# Referência ao nó do jogador na cena
@export var player: CharacterBody2D

# Contêiner que agrupa os Path2D e nós dos patógenos da fase
@export var pathogens_container: Node2D

# Camada de escurecimento ativada durante o debuff da Bolha de Desinformação
@export var darkness_modulate: CanvasModulate

# Tempo limite total da fase em segundos (ex: 180.0 = 3 minutos)
@export var phase_time_limit: float = 180.0

# Referência à Nuvem de Desinformação da fase
@export var disinformation_cloud: Area2D

# --- VARIÁVEIS DE ESTADO DA FASE ---
var delivered_syringes: int = 0
var delivered_ampoules: int = 0
var time_left: float = 0.0
var timer_active: bool = true


func _ready() -> void:
	# Inicia a trilha sonora da fase e interrompe a música de menu
	AudioManager.play_phase_music()

	# Mantém o controlador ativo no pause, mas garante que os filhos congelem normalmente
	process_mode = Node.PROCESS_MODE_ALWAYS
	for child in get_children():
		if child.process_mode == Node.PROCESS_MODE_INHERIT:
			child.process_mode = Node.PROCESS_MODE_PAUSABLE

	if player == null:
		push_warning("LevelController: O nó do Player não foi atribuído no Inspector!")
		return

	if darkness_modulate != null:
		darkness_modulate.visible = false

	time_left = phase_time_limit

	# Conecta os eventos de inventário, debuff e derrota do jogador
	player.component_dropped.connect(_on_player_component_dropped)
	player.component_delivered.connect(_on_player_component_delivered)
	player.debuff_state_changed.connect(_on_player_debuff_state_changed)
	player.game_over.connect(_on_player_game_over)

	# Conecta o sinal da Bolha de Desinformação a todos os patógenos da fase
	_connect_pathogens_to_debuff()

	# Adia a emissão inicial para garantir que o HUD já esteja pronto na árvore
	call_deferred("emit_initial_signals")


func _process(delta: float) -> void:
	if get_tree().paused or not timer_active:
		return

	if time_left > 0.0:
		time_left = maxf(time_left - delta, 0.0)
		time_updated.emit(time_left)

		if time_left <= 0.0:
			_on_phase_time_up()


# --- SISTEMA DE PAUSE E DEBUG ---
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()

	# --- DEBUG TEMPORÁRIO PARA TESTES ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_5:
			delivered_ampoules += 1
			delivered_syringes += 1
		elif event.keycode == KEY_6:
			print("DEBUG: Dropando Seringa...")
			var drop_pos: Vector2 = player.global_position if player != null else Vector2(400, 300)
			_on_player_component_dropped("Syringe", drop_pos)
		elif event.keycode == KEY_7:
			print("DEBUG: Dropando Ampola Rosa...")
			var drop_pos: Vector2 = player.global_position if player != null else Vector2(450, 300)
			_on_player_component_dropped("Ampoule_Pink", drop_pos)
		elif event.keycode == KEY_8:
			print("DEBUG: Dropando Ampola Amarela...")
			var drop_pos: Vector2 = player.global_position if player != null else Vector2(500, 300)
			_on_player_component_dropped("Ampoule_Yellow", drop_pos)
		elif event.keycode == KEY_9:
			print("DEBUG: Dropando Ampola Verde...")
			var drop_pos: Vector2 = player.global_position if player != null else Vector2(550, 300)
			_on_player_component_dropped("Ampoule_Green", drop_pos)


# Envia os valores iniciais de tempo e objetivos para preencher o HUD ao iniciar a fase
func emit_initial_signals() -> void:
	time_updated.emit(time_left)
	objectives_updated.emit(delivered_syringes, required_syringes, delivered_ampoules, required_ampoules)


# Alterna o estado de pausa da partida quando a fase ainda está em andamento
func toggle_pause() -> void:
	if not timer_active:
		return

	if pause_menu != null:
		if pause_menu.options_overlay_instance != null:
			return
		if pause_menu.root_control.visible:
			pause_menu.resume_game()
		else:
			pause_menu.pause_game()
	else:
		# Fallback caso o PauseMenu ainda não tenha sido atribuído no Inspector
		get_tree().paused = not get_tree().paused


# Encerra o cronômetro e congela jogador, nuvem e patógenos no fim da fase
func verify_final(msg: String) -> void:
	if not timer_active:
		return

	timer_active = false
	print(msg)

	if player != null and player.has_method("stop_player"):
		player.stop_player()

	if disinformation_cloud != null and disinformation_cloud.has_method("stop_cloud"):
		disinformation_cloud.stop_cloud()

	if pathogens_container != null:
		for child in pathogens_container.find_children("*", "Area2D", true, false):
			child.set_physics_process(false)


# --- CONEXÃO AUTOMÁTICA DOS PATÓGENOS ---
func _connect_pathogens_to_debuff() -> void:
	if pathogens_container == null:
		return

	# Localiza recursivamente todos os patógenos (Area2D) capazes de reagir ao debuff
	for child in pathogens_container.find_children("*", "Area2D", true, false):
		if child.has_method("on_player_debuff_changed"):
			player.debuff_state_changed.connect(child.on_player_debuff_changed)


# --- RESPOSTAS AOS SINAIS DO JOGADOR ---
# Instancia no chão o componente derrubado quando o jogador sofre dano
func _on_player_component_dropped(component_type: String, drop_position: Vector2) -> void:
	var target_scene: PackedScene = syringe_scene if component_type == "Syringe" else ampoule_scene
	if target_scene == null:
		push_warning("LevelController: Cenas Syringe/Ampoule não atribuídas no Inspector!")
		return

	var dropped_item := target_scene.instantiate()
	dropped_item.component_type = component_type
	dropped_item.global_position = drop_position
	dropped_item.process_mode = Node.PROCESS_MODE_PAUSABLE

	call_deferred("add_child", dropped_item)
	print("Fase: Componente '", component_type, "' criado no chão em ", drop_position)


# Contabiliza o item entregue na Tenda de Contenção e verifica condição de vitória
func _on_player_component_delivered(component_type: String) -> void:
	if component_type == "Syringe":
		delivered_syringes += 1
	elif component_type.begins_with("Ampoule"):
		delivered_ampoules += 1

	print("Fase: Seringas entregues: ", delivered_syringes, "/", required_syringes, " | Ampolas entregues: ", delivered_ampoules, "/", required_ampoules)
	objectives_updated.emit(delivered_syringes, required_syringes, delivered_ampoules, required_ampoules)

	# A vitória exige o cumprimento simultâneo das metas de seringas e ampolas
	if delivered_syringes >= required_syringes and delivered_ampoules >= required_ampoules:
		_on_level_won()


# Ativa ou desativa o escurecimento do cenário conforme o estado da Bolha de Desinformação
func _on_player_debuff_state_changed(is_active: bool) -> void:
	if darkness_modulate != null:
		darkness_modulate.visible = is_active
	print("Fase: Redução de visão da Bolha alterada para: ", is_active)


# Trata a derrota por esgotamento de vidas do jogador
func _on_player_game_over() -> void:
	verify_final("Fase: Fim de jogo! Exibir tela de derrota.")
	AudioManager.stop_music()
	AudioManager.play_sfx("game_over")
	if game_over_screen != null:
		game_over_screen.show_game_over("vidas", wing_id)


# Executa a sequência de vitória, anima a remoção dos inimigos e exibe a tela final
func _on_level_won() -> void:
	verify_final("Fase: VITÓRIA! Iniciando limpeza dos inimigos...")
	AudioManager.stop_music()

	get_tree().call_group("virus", "start_death_sequence")
	if disinformation_cloud != null and disinformation_cloud.has_method("start_death_sequence"):
		disinformation_cloud.start_death_sequence()

	await get_tree().create_timer(2.0).timeout
	AudioManager.play_sfx("game_win")

	if victory_screen != null:
		var total_delivered: int = delivered_syringes + delivered_ampoules
		var total_required: int = required_syringes + required_ampoules
		var remaining_lives: int = player.current_lives if player != null else 3
		victory_screen.show_victory(wing_id, total_delivered, total_required, time_left, remaining_lives, 3)

	print("Animação dos inimigos concluída! Subindo tela de vitória.")


# Trata a derrota por término do cronômetro da fase
func _on_phase_time_up() -> void:
	verify_final("Fase: O tempo esgotou! GAME OVER por cronômetro.")
	AudioManager.stop_music()
	AudioManager.play_sfx("game_over_time")
	if game_over_screen != null:
		game_over_screen.show_game_over("tempo", wing_id)
