extends CanvasLayer

@export_group("Referências Externas")
@export var player: CharacterBody2D
@export var level_controller: Node2D

@export_group("Texturas - Vidas")
@export var heart_full: Texture2D
@export var heart_empty: Texture2D

@export_group("Texturas - EPI")
@export var shield_full: Texture2D
@export var shield_empty: Texture2D

@export_group("Nós do HUD - Status")
@export var lives_box: HBoxContainer
@export var epi_box: HBoxContainer
@export var buff_box: HBoxContainer
@export var buff_label: Label
@export var debuff_box: HBoxContainer
@export var debuff_label: Label
@export var grace_box: HBoxContainer
@export var grace_label: Label

@export_group("Nós do HUD - Tempo")
@export var time_label: Label

@export_group("Nós do HUD - Objetivos")
@export var syringe_label: Label
@export var ampoule_label: Label

func _ready():
	if player == null or level_controller == null:
		push_warning("HUD: Player ou LevelController não atribuídos no Inspector!")
		return

	# Garante que as caixas de tempo comecem ocultas
	buff_box.visible = false
	debuff_box.visible = false
	grace_box.visible = false

	# 1. Conecta os sinais do Player
	player.lives_changed.connect(update_lives)
	player.epi_charges_changed.connect(update_epi_charges)
	
	# Liga/desliga a visibilidade das caixas baseado nos sinais do Player
	player.shield_state_changed.connect(func(is_active: bool): buff_box.visible = is_active)
	player.debuff_state_changed.connect(func(is_active: bool): debuff_box.visible = is_active)
	player.grace_state_changed.connect(func(is_active: bool): grace_box.visible = is_active)

	# 2. Conecta os sinais do LevelController
	level_controller.time_updated.connect(update_time)
	level_controller.objectives_updated.connect(update_objectives)

	# 3. Força a atualização inicial da interface
	update_lives(player.current_lives)
	update_epi_charges(player.epi_charges)

func _process(_delta):
	if player == null: return
	
	# Lê os cronômetros internos do Player e formata para o HUD (arredondando para cima)
	if buff_box.visible and player.epi_timer != null:
		buff_label.text = str(ceil(player.epi_timer.time_left)) + "s"
		
	if debuff_box.visible and player.debuff_timer != null:
		debuff_label.text = str(ceil(player.debuff_timer.time_left)) + "s"
		
	if grace_box.visible and player.grace_timer != null:
		grace_label.text = str(ceil(player.grace_timer.time_left)) + "s"

# --- FUNÇÕES DE ATUALIZAÇÃO VISUAL ---

func update_lives(current_lives: int):
	var heart_icons = lives_box.get_children()
	for i in range(heart_icons.size()):
		if heart_icons[i] is TextureRect:
			if i < current_lives:
				heart_icons[i].texture = heart_full
			else:
				heart_icons[i].texture = heart_empty

func update_epi_charges(current_charges: int):
	var shield_icons = epi_box.get_children()
	for i in range(shield_icons.size()):
		if shield_icons[i] is TextureRect:
			if i < current_charges:
				shield_icons[i].texture = shield_full
			else:
				shield_icons[i].texture = shield_empty

func update_time(time_left: float):
	# Converte os segundos corridos em formato MM:SS
	var minutes = int(time_left) / 60
	var seconds = int(time_left) % 60
	time_label.text = "%d:%02d" % [minutes, seconds]

func update_objectives(delivered_syringes: int, required_syringes: int, delivered_ampoules: int, required_ampoules: int):
	syringe_label.text = "%d/%d" % [delivered_syringes, required_syringes]
	ampoule_label.text = "%d/%d" % [delivered_ampoules, required_ampoules]
