extends Node2D

# --- Tela de derrota --- 
@export var game_over_screen: CanvasLayer

# --- Tela de vitoria ---
@export var victory_screen: CanvasLayer
@export var wing_id: String = "bcg"

# --- Referencia ao pause menu ---
@export var pause_menu: CanvasLayer

# --- SINAIS PARA O HUD ---
signal time_updated(time_left: float)
signal objectives_updated(delivered_syringes: int, required_syringes: int, delivered_ampoules: int, required_ampoules: int)

# --- CONFIGURAÇÕES NO INSPECTOR ----
@export var syringe_scene: PackedScene
@export var ampoule_scene: PackedScene

@export_group("Objetivos da Fase")
@export var required_syringes: int = 1
@export var required_ampoules: int = 3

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
var delivered_syringes: int = 0
var delivered_ampoules: int = 0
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
		darkness_modulate.visible = false

	time_left = phase_time_limit

	# 1. Conecta os sinais de inventário e vida do Player
	player.component_dropped.connect(_on_player_component_dropped)
	player.component_delivered.connect(_on_player_component_delivered)
	player.debuff_state_changed.connect(_on_player_debuff_state_changed)
	player.game_over.connect(_on_player_game_over)

	# 2. Conecta o sinal da Bolha de Desinformação a todos os vírus da fase
	_connect_pathogens_to_debuff()
	
	# Garante que os contadores no HUD nasçam preenchidos (ex: "0/1" e "0/3")
	call_deferred("emit_initial_signals")

# Envia o estado inicial para o HUD
func emit_initial_signals():
	time_updated.emit(time_left)
	objectives_updated.emit(delivered_syringes, required_syringes, delivered_ampoules, required_ampoules)
	
func _process(delta: float) -> void:
	# Se o jogo estiver pausado, interrompe imediatamente o cronômetro da fase
	if get_tree().paused:
		return
	
	if not timer_active:
		return

	if time_left > 0.0:
		time_left -= delta
		
		# Dispara sinal para o HUD atualizar o relógio visualmente
		time_updated.emit(time_left)
		
		if time_left <= 0.0:
			time_left = 0.0
			time_updated.emit(time_left) # Zera no HUD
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
func _on_player_component_dropped(component_type: String, drop_position: Vector2):
	var dropped_item = null
	
	# Decide qual das duas cenas construir
	if component_type == "Syringe":
		if syringe_scene != null:
			dropped_item = syringe_scene.instantiate()
	else:
		if ampoule_scene != null:
			dropped_item = ampoule_scene.instantiate()
			
	# Aviso de segurança
	if dropped_item == null:
		push_warning("LevelController: Cenas Syringe/Ampoule não atribuídas no Inspector!")
		return

	dropped_item.component_type = component_type
	dropped_item.global_position = drop_position
	dropped_item.process_mode = Node.PROCESS_MODE_PAUSABLE

	call_deferred("add_child", dropped_item)
	print("Fase: Componente '", component_type, "' criado no chão em ", drop_position)

# Roda quando o jogador pisa na Tenda de Contenção com um componente
func _on_player_component_delivered(component_type: String):
	# Contabiliza corretamente o item entregue
	if component_type == "Syringe":
		delivered_syringes += 1
	elif component_type.begins_with("Ampoule"):
		delivered_ampoules += 1

	print("Fase: Seringas entregues: ", delivered_syringes, "/", required_syringes, " | Ampolas entregues: ", delivered_ampoules, "/", required_ampoules)

	# Avisa o HUD para mudar o texto (ex: de "0/3" para "1/3")
	objectives_updated.emit(delivered_syringes, required_syringes, delivered_ampoules, required_ampoules)

	# Vitória só acontece quando as DUAS metas forem batidas
	if delivered_syringes >= required_syringes and delivered_ampoules >= required_ampoules:
		_on_level_won()

func _on_player_debuff_state_changed(is_active: bool) -> void:
	if darkness_modulate != null:
		darkness_modulate.visible = is_active
	print("Fase: Redução de visão da Bolha alterada para: ", is_active)

func _on_player_game_over():
	verify_final("Fase: Fim de jogo! Exibir tela de derrota.")
	AudioManager.play_sfx("game_over")
	if game_over_screen != null:
		game_over_screen.exibir_derrota("vidas", wing_id)

func _on_level_won():
	verify_final("Fase: VITÓRIA! Iniciando limpeza dos inimigos...")
	AudioManager.play_sfx("game_win")
	
	get_tree().call_group("virus", "start_death_sequence")
	if disinformation_cloud != null and disinformation_cloud.has_method("start_death_sequence"):
		disinformation_cloud.start_death_sequence()
	
	await get_tree().create_timer(2.0).timeout
	if victory_screen != null:
		var total_entregues := delivered_syringes + delivered_ampoules
		var total_necessarios := required_syringes + required_ampoules
		var vidas : int = player.current_lives if player != null else 3
		victory_screen.exibir_vitoria(wing_id, total_entregues, total_necessarios, time_left, vidas, 3)
	print("Animação dos inimigos concluída! Subindo tela de vitória.")
	
func _on_phase_time_up() -> void:
	verify_final("Fase: O tempo esgotou! GAME OVER por cronômetro.")
	AudioManager.play_sfx("game_over_time")
	if game_over_screen != null:
		game_over_screen.exibir_derrota("tempo", wing_id)

# --- SISTEMA DE PAUSE E DEBUG ---
func _unhandled_input(event: InputEvent):
	if event.is_action_pressed("pause"):
		toggle_pause()
		
	# --- DEBUG TEMPORÁRIO PARA TESTES ---
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_5:
			delivered_ampoules += 1
			delivered_syringes += 1
		if event.keycode == KEY_6:
			print("DEBUG: Dropando Seringa...")
			var pos = player.global_position if player != null else Vector2(400, 300)
			_on_player_component_dropped("Syringe", pos)
		elif event.keycode == KEY_7:
			print("DEBUG: Dropando Ampola Rosa...")
			var pos = player.global_position if player != null else Vector2(450, 300)
			_on_player_component_dropped("Ampoule_Pink", pos)
		elif event.keycode == KEY_8:
			print("DEBUG: Dropando Ampola Amarela...")
			var pos = player.global_position if player != null else Vector2(500, 300)
			_on_player_component_dropped("Ampoule_Yellow", pos)
		elif event.keycode == KEY_9:
			print("DEBUG: Dropando Ampola Verde...")
			var pos = player.global_position if player != null else Vector2(550, 300)
			_on_player_component_dropped("Ampoule_Green", pos)

func toggle_pause():
	if not timer_active:
		return
	
	if pause_menu != null:
		if pause_menu.root_control.visible:
			pause_menu.retomar_jogo()
		else:
			pause_menu.pausar_jogo()
	else:
		# Fallback caso o PauseMenu ainda não tenha sido arrastado no Inspector
		get_tree().paused = not get_tree().paused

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
