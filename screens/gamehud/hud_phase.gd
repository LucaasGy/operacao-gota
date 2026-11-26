extends CanvasLayer

# --- CONFIGURAÇÕES NO INSPECTOR ---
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


func _ready() -> void:
	if player == null or level_controller == null:
		push_warning("HUD: Player ou LevelController não atribuídos no Inspector!")
		return

	# Garante que os indicadores de efeitos temporários iniciem ocultos
	buff_box.visible = false
	debuff_box.visible = false
	grace_box.visible = false

	# Conecta os sinais de vidas, EPI e efeitos temporários do jogador
	player.lives_changed.connect(update_lives)
	player.epi_charges_changed.connect(update_epi_charges)
	player.shield_state_changed.connect(func(is_active: bool) -> void: buff_box.visible = is_active)
	player.debuff_state_changed.connect(func(is_active: bool) -> void: debuff_box.visible = is_active)
	player.grace_state_changed.connect(func(is_active: bool) -> void: grace_box.visible = is_active)

	# Conecta os sinais de cronômetro e metas de entrega do controlador da fase
	level_controller.time_updated.connect(update_time)
	level_controller.objectives_updated.connect(update_objectives)

	# Sincroniza os indicadores iniciais com o estado de partida do jogador
	update_lives(player.current_lives)
	update_epi_charges(player.epi_charges)


# Atualiza em tempo real os contadores visuais de efeitos temporários ativos no jogador
func _process(_delta: float) -> void:
	if player == null:
		return

	if buff_box.visible and player.epi_timer != null:
		buff_label.text = "%ds" % ceili(player.epi_timer.time_left)

	if debuff_box.visible and player.debuff_timer != null:
		debuff_label.text = "%ds" % ceili(player.debuff_timer.time_left)

	if grace_box.visible and player.grace_timer != null:
		grace_label.text = "%ds" % ceili(player.grace_timer.time_left)


# --- FUNÇÕES DE ATUALIZAÇÃO VISUAL ---
# Atualiza os ícones de coração conforme a quantidade atual de vidas
func update_lives(current_lives: int) -> void:
	var heart_icons := lives_box.get_children()
	for i in range(heart_icons.size()):
		if heart_icons[i] is TextureRect:
			heart_icons[i].texture = heart_full if i < current_lives else heart_empty


# Atualiza os ícones de escudo conforme as cargas restantes de EPI
func update_epi_charges(current_charges: int) -> void:
	var shield_icons := epi_box.get_children()
	for i in range(shield_icons.size()):
		if shield_icons[i] is TextureRect:
			shield_icons[i].texture = shield_full if i < current_charges else shield_empty


# Formata e exibe o tempo restante da fase no padrão M:SS
func update_time(time_left: float) -> void:
	var total_seconds: int = maxi(0, int(time_left))
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	time_label.text = "%d:%02d" % [minutes, seconds]


# Atualiza os contadores de seringas e ampolas entregues na Tenda de Contenção
func update_objectives(delivered_syringes: int, required_syringes: int, delivered_ampoules: int, required_ampoules: int) -> void:
	syringe_label.text = "%d/%d" % [delivered_syringes, required_syringes]
	ampoule_label.text = "%d/%d" % [delivered_ampoules, required_ampoules]
