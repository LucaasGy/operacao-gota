extends CanvasLayer

# --- CONSTANTES ---
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Identidade visual e nome do setor correspondente a cada ala
const WING_THEMES := {
	"bcg": {"sector": "Recepção — Vacina BCG", "color": Color("#EC407A")},
	"febre_amarela": {"sector": "Pediatria — Febre Amarela", "color": Color("#FFCA28")},
	"hepatite_b": {"sector": "Bloco Operatório — Hepatite B", "color": Color("#E53935")},
	"triplice_viral": {"sector": "Laboratório — Tríplice Viral", "color": Color("#2196F3")},
	"covid19": {"sector": "UTI Central — COVID-19", "color": Color("#43A047")}
}

# Dicas exibidas aleatoriamente na derrota por término do cronômetro
const TIME_TIPS := [
	"Planeje sua rota: colete os componentes nas Salas Seguras mais próximas antes de cruzar corredores patrulhados.",
	"Entregue os componentes na Tenda de Contenção assim que coletá-los para não perdê-los em uma colisão.",
	"Evite permanecer dentro da Nuvem de Desinformação, a redução de visão atrasa sua navegação pela ala."
]

# Dicas exibidas aleatoriamente na derrota por esgotamento de vidas
const LIVES_TIPS := [
	"Lembre-se: O EPI protege contra o contato com patógenos, mas não bloqueia a Nuvem de Desinformação.",
	"Atingido pela Nuvem de Desinformação? Use um Núcleo de Pesquisa para curar o debuff e fazer os patógenos perderem o foco.",
	"Ao perder uma vida, o componente carregado cai no chão — recupere-o antes de seguir para a Tenda de Contenção.",
	"As Salas Seguras e a Tenda de Contenção são zonas protegidas onde os patógenos não podem entrar."
]

# --- REFERÊNCIAS AOS NÓS ---
@onready var root_control: Control = %RootControl
@onready var collapse_overlay: ColorRect = %CollapseOverlay
@onready var modal_card: PanelContainer = %ModalCard
@onready var header_panel: PanelContainer = %HeaderPanel
@onready var title_label: Label = %TitleLabel
@onready var reason_panel: PanelContainer = %ReasonPanel
@onready var sector_failure_label: Label = %SectorFailureLabel
@onready var reason_description_label: Label = %ReasonDescriptionLabel
@onready var dynamic_tip_label: Label = %DynamicTipLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false

	%RetryButton.pressed.connect(_on_retry_pressed)
	%StageSelectButton.pressed.connect(_on_stage_select_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)


# Exibe a tela de derrota configurando cor, mensagem e dica conforme o motivo ("tempo" ou "vidas")
func show_game_over(reason: String = "vidas", wing_id: String = "") -> void:
	var resolved_wing_id := wing_id
	if resolved_wing_id.is_empty():
		var config := ConfigFile.new()
		if config.load(SAVE_PATH) == OK:
			resolved_wing_id = config.get_value("sessao", "ala_selecionada", "bcg")
		else:
			resolved_wing_id = "bcg"

	var wing_data: Dictionary = WING_THEMES.get(resolved_wing_id, WING_THEMES["bcg"])
	sector_failure_label.text = "Ala: " + wing_data["sector"]

	var theme_color: Color
	if reason == "tempo":
		# Usa o tom roxo da Nuvem de Desinformação para derrota por cronômetro
		theme_color = Color("#7B1FA2")
		collapse_overlay.color = Color(0.231373, 0.0, 0.52549, 0.80)
		title_label.text = "O TEMPO ESGOTOU!"
		reason_description_label.text = "O cronômetro da ala zerou antes da entrega completa das seringas e ampolas na Tenda de Contenção."
		dynamic_tip_label.text = TIME_TIPS.pick_random()
	else:
		# Usa a cor do patógeno da ala atual para derrota por vidas zeradas
		theme_color = wing_data["color"]
		collapse_overlay.color = Color(theme_color.r * 0.45, theme_color.g * 0.45, theme_color.b * 0.45, 0.82)
		title_label.text = "CONTAMINAÇÃO CRÍTICA!"
		reason_description_label.text = "Sua vida chegou a zero após exposição aos patógenos da ala."
		dynamic_tip_label.text = LIVES_TIPS.pick_random()

	_apply_theme_color(theme_color)
	root_control.visible = true

	# Animação de entrada do cartão de derrota
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.92, 0.92)
	modal_card.modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(modal_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_card, "modulate:a", 1.0, 0.18)


# Aplica a cor temática às bordas e ao cabeçalho do cartão de derrota
func _apply_theme_color(color: Color) -> void:
	var card_style := modal_card.get_theme_stylebox("panel") as StyleBoxFlat
	if card_style != null:
		card_style.border_color = color

	var header_style := header_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if header_style != null:
		header_style.bg_color = color.darkened(0.28)
		header_style.border_color = color.lightened(0.2)

	var reason_style := reason_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if reason_style != null:
		reason_style.border_color = color


# --- CALLBACKS DOS BOTÕES ---
# Reinicia a fase atual do zero com a trilha sonora reiniciada
func _on_retry_pressed() -> void:
	get_tree().paused = false
	AudioManager.restart_phase_music()
	get_tree().reload_current_scene()


# Retorna à tela de seleção de alas com a música de menu
func _on_stage_select_pressed() -> void:
	get_tree().paused = false
	AudioManager.play_menu_music()
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)


# Retorna ao Menu Principal com a música de menu
func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	AudioManager.play_menu_music()
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
