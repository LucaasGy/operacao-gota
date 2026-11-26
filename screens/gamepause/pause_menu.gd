extends CanvasLayer

# --- CONSTANTES ---
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const SCENE_OPTIONS := preload("res://screens/gameoptions/options_menu.tscn")

# Título e cor de destaque exibidos no resumo da missão por ala
const WING_INFO := {
	"bcg": {"title": "Recepção — Tuberculose (BCG)", "color": Color("#EC407A")},
	"febre_amarela": {"title": "Pediatria — Febre Amarela", "color": Color("#FFCA28")},
	"hepatite_b": {"title": "Bloco Operatório — Hepatite B", "color": Color("#E53935")},
	"triplice_viral": {"title": "Laboratório — Tríplice Viral", "color": Color("#2196F3")},
	"covid19": {"title": "UTI Central — COVID-19", "color": Color("#43A047")}
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Referência da HUD da Fase")
@export var hud_phase: CanvasLayer

# --- VARIÁVEIS DE ESTADO ---
var options_overlay_instance: Control = null

# --- REFERÊNCIAS AOS NÓS ---
@onready var root_control: Control = %RootControl
@onready var modal_card: PanelContainer = %ModalCard
@onready var summary_panel: PanelContainer = %SummaryPanel
@onready var mission_title_label: Label = %MissionTitleLabel
@onready var components_status_label: Label = %ComponentsStatusLabel
@onready var time_status_label: Label = %TimeStatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false

	%ContinueButton.pressed.connect(resume_game)
	%RestartButton.pressed.connect(_on_restart_pressed)
	%OptionsButton.pressed.connect(_on_options_pressed)
	%StageSelectButton.pressed.connect(_on_stage_select_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)


# Fecha o menu de pausa caso já esteja aberto (e sem o overlay de Opções por cima)
func _unhandled_input(event: InputEvent) -> void:
	if not root_control.visible or options_overlay_instance != null:
		return

	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		resume_game()


# Atualiza o resumo da fase, exibe o modal e pausa a árvore da cena
func pause_game() -> void:
	_update_mission_summary()
	root_control.visible = true
	get_tree().paused = true

	# Animação de entrada do cartão de pausa
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.94, 0.94)
	var tween := create_tween()
	tween.tween_property(modal_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Oculta o menu de pausa e retoma a fase no fim do frame para evitar disparo residual de ações
func resume_game() -> void:
	root_control.visible = false
	get_tree().set_deferred("paused", false)


# Preenche o painel de resumo com a ala ativa, tempo restante e progresso da HUD
func _update_mission_summary() -> void:
	# Lê a ala ativa gravada no arquivo de sessão
	var config := ConfigFile.new()
	var wing_id := "bcg"
	if config.load(SAVE_PATH) == OK:
		wing_id = config.get_value("sessao", "ala_selecionada", "bcg")

	var wing_data: Dictionary = WING_INFO.get(wing_id, WING_INFO["bcg"])
	mission_title_label.text = wing_data["title"]

	var summary_style := summary_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if summary_style != null:
		summary_style.border_color = wing_data["color"]

	# Usa a HUD atribuída no Inspector ou busca automaticamente na cena atual
	var hud := hud_phase
	if hud == null:
		var current_scene := get_tree().current_scene
		if current_scene != null:
			hud = current_scene.find_child("HUDPhase", true, false)

	if hud != null:
		var time_text: String = hud.time_label.text if hud.get("time_label") else "03:00"
		var syringe_text: String = hud.syringe_label.text if hud.get("syringe_label") else "0/1"
		var ampoule_text: String = hud.ampoule_label.text if hud.get("ampoule_label") else "0/3"

		# Padroniza o relógio com zero à esquerda (ex: "0:37" -> "00:37")
		if time_text.length() == 4:
			time_text = "0" + time_text

		time_status_label.text = "Tempo restante: " + time_text
		components_status_label.text = "Seringa: %s  •  Ampolas: %s" % [syringe_text, ampoule_text]
	else:
		time_status_label.text = "Tempo restante: --:--"
		components_status_label.text = "Componentes: em coleta"


# --- CALLBACKS DOS BOTÕES ---
# Abre o menu de opções em modo overlay sobre a fase pausada
func _on_options_pressed() -> void:
	if options_overlay_instance != null:
		return

	modal_card.visible = false
	options_overlay_instance = SCENE_OPTIONS.instantiate()
	options_overlay_instance.is_overlay_mode = true
	options_overlay_instance.overlay_closed.connect(_on_options_overlay_closed)
	root_control.add_child(options_overlay_instance)


# Restaura a visibilidade do menu de pausa quando o overlay de Opções é fechado
func _on_options_overlay_closed() -> void:
	options_overlay_instance = null
	modal_card.visible = true


# Reinicia a fase atual do zero com a trilha sonora reiniciada
func _on_restart_pressed() -> void:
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
