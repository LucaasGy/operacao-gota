extends CanvasLayer

const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const ALAS_CORES := {
	"bcg": {"setor": "Recepção — Vacina BCG", "cor": Color("#EC407A")},
	"febre_amarela": {"setor": "Pediatria — Febre Amarela", "cor": Color("#FFCA28")},
	"hepatite_b": {"setor": "Bloco Operatório — Hepatite B", "cor": Color("#E53935")},
	"triplice_viral": {"setor": "Laboratório — Tríplice Viral", "cor": Color("#2196F3")},
	"covid19": {"setor": "UTI Central — COssVID-19", "cor": Color("#43A047")}
}

const DICAS_TEMPO := [
	"Planeje sua rota: colete os componentes nas Salas Seguras mais próximas antes de cruzar corredores patrulhados.",
	"Entregue os componentes na Tenda de Contenção assim que coletá-los para não perdê-los em uma colisão.",
	"Evite permanecer dentro da Nuvem de Desinformação — a redução de visão atrasa sua navegação pela ala."
]

const DICAS_VIDAS := [
	"Lembre-se: O EPI protege contra o contato com patógenos, mas não bloqueia a Nuvem de Desinformação.",
	"Atingido pela Nuvem de Desinformação? Use um Núcleo de Pesquisa para curar o debuff e fazer os patógenos perderem o foco.",
	"Ao perder uma vida, o componente carregado cai no chão — recupere-o antes de seguir para a Tenda de Contenção.",
	"As Salas Seguras e a Tenda de Contenção são zonas protegidas onde os patógenos não podem entrar."
]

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

# motivo: "tempo" (cronômetro zerou) ou "vidas" (vidas chegaram a zero)
func exibir_derrota(motivo: String = "vidas", ala_id: String = "") -> void:
	var id_resolvido := ala_id
	if id_resolvido == "":
		var config := ConfigFile.new()
		if config.load(SAVE_PATH) == OK:
			id_resolvido = config.get_value("sessao", "ala_selecionada", "bcg")
		else:
			id_resolvido = "bcg"
	
	var dados_ala: Dictionary = ALAS_CORES.get(id_resolvido, ALAS_CORES["bcg"])
	sector_failure_label.text = "Setor: " + dados_ala["setor"]
	
	var cor_tema: Color
	if motivo == "tempo":
		# Roxo da Nuvem de Desinformação
		cor_tema = Color("#7B1FA2")
		collapse_overlay.color = Color(0.231373, 0.0, 0.52549, 0.80)
		title_label.text = "O TEMPO ESGOTOU!"
		reason_description_label.text = "O cronômetro da ala zerou antes da entrega completa das seringas e ampolas na Tenda de Contenção."
		dynamic_tip_label.text = DICAS_TEMPO[randi() % DICAS_TEMPO.size()]
	else:
		# Tom do patógeno da ala atual
		cor_tema = dados_ala["cor"]
		collapse_overlay.color = Color(cor_tema.r * 0.45, cor_tema.g * 0.45, cor_tema.b * 0.45, 0.82)
		title_label.text = "CONTAMINAÇÃO CRÍTICA!"
		reason_description_label.text = "Sua vida chegou a zero após exposição aos patógenos da ala."
		dynamic_tip_label.text = DICAS_VIDAS[randi() % DICAS_VIDAS.size()]
	
	_aplicar_cor_tema(cor_tema)
	root_control.visible = true
	
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.92, 0.92)
	modal_card.modulate.a = 0.0
	
	var tw := create_tween().set_parallel(true)
	tw.tween_property(modal_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal_card, "modulate:a", 1.0, 0.18)

func _aplicar_cor_tema(cor: Color) -> void:
	var style_card := modal_card.get_theme_stylebox("panel") as StyleBoxFlat
	if style_card:
		style_card.border_color = cor
	
	var style_header := header_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style_header:
		style_header.bg_color = cor.darkened(0.28)
		style_header.border_color = cor.lightened(0.2)
	
	var style_reason := reason_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style_reason:
		style_reason.border_color = cor

func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_stage_select_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
