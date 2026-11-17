extends CanvasLayer

const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const SCENE_OPTIONS := preload("res://screens/gameoptions/options_menu.tscn")
var options_overlay_instance: Control = null

@export_group("Referência da HUD da Fase")
@export var hud_phase: CanvasLayer

const ALAS_INFO := {
	"bcg": {"titulo": "Recepção — Tuberculose (BCG)", "cor": Color("#EC407A")},
	"febre_amarela": {"titulo": "Pediatria — Febre Amarela", "cor": Color("#FFCA28")},
	"hepatite_b": {"titulo": "Bloco Operatório — Hepatite B", "cor": Color("#E53935")},
	"triplice_viral": {"titulo": "Laboratório — Tríplice Viral", "cor": Color("#2196F3")},
	"covid19": {"titulo": "UTI Central — COVID-19", "cor": Color("#43A047")}
}

@onready var root_control: Control = %RootControl
@onready var modal_card: PanelContainer = %ModalCard
@onready var summary_panel: PanelContainer = %SummaryPanel
@onready var mission_title_label: Label = %MissionTitleLabel
@onready var components_status_label: Label = %ComponentsStatusLabel
@onready var time_status_label: Label = %TimeStatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false
	
	%ContinueButton.pressed.connect(retomar_jogo)
	%RestartButton.pressed.connect(_on_restart_pressed)
	%OptionsButton.pressed.connect(_on_options_pressed)
	%StageSelectButton.pressed.connect(_on_stage_select_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)
	

	

func _unhandled_input(event: InputEvent) -> void:
	# Se você usa a ação customizada "pause" no InputMap, deixamos o LevelController abrir,
	# e o PauseMenu só fecha se já estiver aberto com "ui_cancel" ou "pause":
	if root_control.visible and (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")):
		get_viewport().set_input_as_handled()
		retomar_jogo()

func pausar_jogo() -> void:
	_atualizar_resumo_missao()
	root_control.visible = true
	get_tree().paused = true
	
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.94, 0.94)
	var tw := create_tween()
	tw.tween_property(modal_card, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func retomar_jogo() -> void:
	root_control.visible = false
	get_tree().paused = false

func _atualizar_resumo_missao() -> void:
	# 1. Lê a ala ativa do save de sessão
	var config := ConfigFile.new()
	var ala_id := "bcg"
	if config.load(SAVE_PATH) == OK:
		ala_id = config.get_value("sessao", "ala_selecionada", "bcg")
	
	var info: Dictionary = ALAS_INFO.get(ala_id, ALAS_INFO["bcg"])
	mission_title_label.text = info["titulo"]
	
	var style_sum := summary_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style_sum:
		style_sum.border_color = info["cor"]
	
	# 2. Busca a HUDPhase (atribuída no Inspector ou automaticamente na cena)
	var hud := hud_phase
	if hud == null:
		hud = get_tree().current_scene.find_child("HUDPhase", true, false)
	
	if hud != null:
		var tempo_txt: String = hud.time_label.text if hud.get("time_label") else "03:00"
		var seringa_txt: String = hud.syringe_label.text if hud.get("syringe_label") else "0/1"
		var ampola_txt: String = hud.ampoule_label.text if hud.get("ampoule_label") else "0/3"
		
		# Formata o tempo com zero à esquerda (ex: "0:37" -> "00:37")
		if tempo_txt.length() == 4:
			tempo_txt = "0" + tempo_txt
		
		time_status_label.text = "Tempo restante: " + tempo_txt
		components_status_label.text = "Seringa: %s  •  Ampolas: %s" % [seringa_txt, ampola_txt]
	else:
		time_status_label.text = "Tempo restante: --:--"
		components_status_label.text = "Componentes: em coleta"





func _on_options_pressed() -> void:
	if options_overlay_instance != null:
		return
	
	modal_card.visible = false
	options_overlay_instance = SCENE_OPTIONS.instantiate()
	options_overlay_instance.modo_overlay = true
	options_overlay_instance.overlay_fechado.connect(_on_options_overlay_closed)
	root_control.add_child(options_overlay_instance)

func _on_options_overlay_closed() -> void:
	options_overlay_instance = null
	modal_card.visible = true
	
func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_stage_select_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
