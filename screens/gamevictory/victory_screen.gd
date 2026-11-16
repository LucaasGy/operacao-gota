extends CanvasLayer

const SCENE_BRIEFING := "res://screens/gamestagebriefing/stage_briefing.tscn"
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SCENE_NOTEBOOK := "res://screens/gamevaccinecard/vaccine_card.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const ALAS_ORDEM := [
	{
		"id": "bcg",
		"vacina": "BCG (Tuberculose)",
		"setor": "Recepção",
		"cor": Color("#EC407A"),
		"sprite_vacina": "res://sprites/vaccinecomponent/syringe/seringa_rosa.png"
	},
	{
		"id": "febre_amarela",
		"vacina": "Febre Amarela",
		"setor": "Pediatria",
		"cor": Color("#FFCA28"),
		"sprite_vacina": "res://sprites/vaccinecomponent/syringe/seringa_dourada.png"
	},
	{
		"id": "hepatite_b",
		"vacina": "Hepatite B",
		"setor": "Bloco Operatório",
		"cor": Color("#E53935"),
		"sprite_vacina": "res://sprites/vaccinecomponent/syringe/seringa_vermelha.png"
	},
	{
		"id": "triplice_viral",
		"vacina": "Tríplice Viral",
		"setor": "Laboratório",
		"cor": Color("#2196F3"),
		"sprite_vacina": "res://sprites/vaccinecomponent/syringe/seringa_azul.png"
	},
	{
		"id": "covid19",
		"vacina": "COVID-19",
		"setor": "UTI Central",
		"cor": Color("#43A047"),
		"sprite_vacina": "res://sprites/vaccinecomponent/syringe/seringa_verde.png"
	}
]

@onready var root_control: Control = %RootControl
@onready var modal_card: PanelContainer = %ModalCard
@onready var phase_info_panel: PanelContainer = %PhaseInfoPanel
@onready var vaccine_label: Label = %VaccineLabel
@onready var components_label: Label = %ComponentsLabel
@onready var wing_cleared_label: Label = %WingClearedLabel
@onready var vaccine_sprite_slot: PanelContainer = %VaccineSpriteSlot
@onready var vaccine_sprite_rect: TextureRect = %VaccineSpriteRect
@onready var time_value_label: Label = %TimeValueLabel
@onready var lives_value_label: Label = %LivesValueLabel
@onready var next_wing_button: Button = %NextWingButton

var ala_atual_id: String = "bcg"
var proxima_ala_id: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false
	
	next_wing_button.pressed.connect(_on_next_wing_pressed)
	%NotebookButton.pressed.connect(_on_notebook_pressed)
	%RetryButton.pressed.connect(_on_retry_pressed)
	%StageSelectButton.pressed.connect(_on_stage_select_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)

func exibir_vitoria(
	ala_id: String,
	componentes_entregues: int,
	componentes_totais: int,
	tempo_restante: float,
	vidas_restantes: int,
	vidas_maximas: int = 3
) -> void:
	ala_atual_id = ala_id
	_registrar_vitoria_no_save(ala_id)
	
	var idx_atual := 0
	for i in range(ALAS_ORDEM.size()):
		if ALAS_ORDEM[i]["id"] == ala_id:
			idx_atual = i
			break
	
	var dados_atual: Dictionary = ALAS_ORDEM[idx_atual]
	vaccine_label.text = "Vacina: %s" % dados_atual["vacina"]
	components_label.text = "Componentes recuperados: %d/%d" % [componentes_entregues, componentes_totais]
	wing_cleared_label.text = "✓ Ala concluída (%s)" % dados_atual["setor"]
	
	var cor_ala: Color = dados_atual["cor"]
	var style_info := phase_info_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style_info:
		style_info.border_color = cor_ala
	
	var style_slot := vaccine_sprite_slot.get_theme_stylebox("panel") as StyleBoxFlat
	if style_slot:
		style_slot.border_color = cor_ala
	
	var caminho_sprite: String = dados_atual["sprite_vacina"]
	if ResourceLoader.exists(caminho_sprite):
		vaccine_sprite_rect.texture = load(caminho_sprite)
	
	var minutos := int(tempo_restante) / 60
	var segundos := int(tempo_restante) % 60
	time_value_label.text = "%02d:%02d" % [minutos, segundos]
	lives_value_label.text = "%d / %d" % [vidas_restantes, vidas_maximas]
	
	if idx_atual + 1 < ALAS_ORDEM.size():
		proxima_ala_id = ALAS_ORDEM[idx_atual + 1]["id"]
		next_wing_button.text = "PRÓXIMA ALA (%s)  ▶" % ALAS_ORDEM[idx_atual + 1]["setor"].to_upper()
	else:
		proxima_ala_id = ""
		next_wing_button.text = "TODAS AS ALAS IMUNIZADAS  ▶"
	
	root_control.visible = true
	
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.92, 0.92)
	modal_card.modulate.a = 0.0
	
	var tw := create_tween().set_parallel(true)
	tw.tween_property(modal_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal_card, "modulate:a", 1.0, 0.18)

func _registrar_vitoria_no_save(ala_id: String) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	
	var desbloqueadas: Array[String] = []
	var salvas = config.get_value("progresso", "desbloqueadas", [])
	desbloqueadas.assign(salvas)
	
	if not desbloqueadas.has(ala_id):
		desbloqueadas.append(ala_id)
	
	config.set_value("progresso", "desbloqueadas", desbloqueadas)
	config.set_value("sessao", "ultima_vacina_desbloqueada", ala_id)
	config.save(SAVE_PATH)

func _on_next_wing_pressed() -> void:
	get_tree().paused = false
	if proxima_ala_id != "":
		var config := ConfigFile.new()
		config.load(SAVE_PATH)
		config.set_value("sessao", "ala_selecionada", proxima_ala_id)
		config.save(SAVE_PATH)
		get_tree().change_scene_to_file(SCENE_BRIEFING)
	else:
		get_tree().change_scene_to_file(SCENE_STAGE_SELECT)

func _on_notebook_pressed() -> void:
	get_tree().paused = false
	if ResourceLoader.exists(SCENE_NOTEBOOK):
		get_tree().change_scene_to_file(SCENE_NOTEBOOK)
	else:
		push_warning("Cena da Caderneta ainda não criada: " + SCENE_NOTEBOOK)

func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _on_stage_select_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)

func _on_main_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
