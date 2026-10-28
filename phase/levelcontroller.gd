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

# --- VARIÁVEIS DE ESTADO DA FASE ---
var delivered_count: int = 0

func _ready():
	if player == null:
		push_warning("LevelController: O nó do Player não foi atribuído no Inspector!")
		return

	# 1. Conecta os sinais de inventário e vida do Player
	player.component_dropped.connect(_on_player_component_dropped)
	player.component_delivered.connect(_on_player_component_delivered)
	player.debuff_state_changed.connect(_on_player_debuff_state_changed)
	player.game_over.connect(_on_player_game_over)

	# 2. Conecta o sinal da Bolha de Desinformação a todos os vírus da fase
	_connect_pathogens_to_debuff()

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
func _on_player_debuff_state_changed(is_active: bool):
	# DEPOIS COLOCAR o liga/desliga efeito escuro na tela (HUD)
	print("Fase: Estado da Bolha alterado para: ", is_active)

# Roda quando as vidas do jogador chegam a zero
func _on_player_game_over():
	# DEPOIS COLOCAR tela derrota
	print("Fase: Fim de jogo! Exibir tela de derrota.")

# Roda quando todos os componentes da fase foram entregues
func _on_level_won():
	# DEPOIS COLOCAR tela vitoria
	print("Fase: VITÓRIA! Todos os componentes foram entregues na Tenda!")

# --- SISTEMA DE PAUSE ---
# A Godot chama essa função automaticamente sempre que apertar um botão
func _unhandled_input(event: InputEvent):
	# Ouve se o botão apertado foi o de pause
	if event.is_action_pressed("pause"):
		toggle_pause()

# Função que liga e desliga o pause
func toggle_pause():
	# Inverte o estado atual (se estava rodando, pausa; se estava pausado, volta a rodar)
	var is_now_paused = not get_tree().paused
	get_tree().paused = is_now_paused
	
	if is_now_paused:
		print("Fase: Jogo PAUSADO.")
		# DEPOIS COLOCAR tela pause
	else:
		print("Fase: Jogo RETOMADO.")
		# DEPOIS TIRAR tela pause
