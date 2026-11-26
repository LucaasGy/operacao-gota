extends CanvasLayer

# --- CONSTANTES ---
const SCENE_BRIEFING := "res://screens/gamestagebriefing/stage_briefing.tscn"
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SCENE_NOTEBOOK := "res://screens/gamevaccinationcard/vaccine_card.tscn"
const SCENE_EPILOGUE := "res://screens/gameepilogue/epilogue_modal.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Sequência oficial das alas, usada para exibir recompensas e determinar a próxima fase
const WINGS_ORDER := [
	{
		"id": "bcg",
		"vaccine": "BCG (Tuberculose)",
		"wing": "Recepção",
		"color": Color("#EC407A"),
		"vaccine_sprite": "res://sprites/vaccinecomponent/syringe/seringa_rosa.png"
	},
	{
		"id": "febre_amarela",
		"vaccine": "Febre Amarela",
		"wing": "Pediatria",
		"color": Color("#FFCA28"),
		"vaccine_sprite": "res://sprites/vaccinecomponent/syringe/seringa_dourada.png"
	},
	{
		"id": "hepatite_b",
		"vaccine": "Hepatite B",
		"wing": "Bloco Operatório",
		"color": Color("#E53935"),
		"vaccine_sprite": "res://sprites/vaccinecomponent/syringe/seringa_vermelha.png"
	},
	{
		"id": "triplice_viral",
		"vaccine": "Tríplice Viral",
		"wing": "Laboratório",
		"color": Color("#2196F3"),
		"vaccine_sprite": "res://sprites/vaccinecomponent/syringe/seringa_azul.png"
	},
	{
		"id": "covid19",
		"vaccine": "COVID-19",
		"wing": "UTI Central",
		"color": Color("#43A047"),
		"vaccine_sprite": "res://sprites/vaccinecomponent/syringe/seringa_verde.png"
	}
]

# --- REFERÊNCIAS AOS NÓS ---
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

# --- VARIÁVEIS DE ESTADO ---
var next_wing_id: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root_control.visible = false

	next_wing_button.pressed.connect(_on_next_wing_pressed)
	%NotebookButton.pressed.connect(_on_notebook_pressed)
	%RetryButton.pressed.connect(_on_retry_pressed)
	%StageSelectButton.pressed.connect(_on_stage_select_pressed)
	%MainMenuButton.pressed.connect(_on_main_menu_pressed)


# Registra a vitória no save, preenche estatísticas da fase e anima a abertura da tela
func show_victory(
	wing_id: String,
	delivered_components: int,
	total_components: int,
	time_left: float,
	remaining_lives: int,
	max_lives: int = 3
) -> void:
	_save_victory_progress(wing_id)

	var current_index := 0
	for i in range(WINGS_ORDER.size()):
		if WINGS_ORDER[i]["id"] == wing_id:
			current_index = i
			break

	var current_wing_data: Dictionary = WINGS_ORDER[current_index]
	vaccine_label.text = "Vacina: %s" % current_wing_data["vaccine"]
	components_label.text = "Componentes recuperados: %d/%d" % [delivered_components, total_components]
	wing_cleared_label.text = "✓ Ala concluída (%s)" % current_wing_data["wing"]

	var wing_color: Color = current_wing_data["color"]
	var info_style := phase_info_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if info_style != null:
		info_style.border_color = wing_color

	var slot_style := vaccine_sprite_slot.get_theme_stylebox("panel") as StyleBoxFlat
	if slot_style != null:
		slot_style.border_color = wing_color

	var sprite_path: String = current_wing_data["vaccine_sprite"]
	if ResourceLoader.exists(sprite_path):
		vaccine_sprite_rect.texture = load(sprite_path)

	var total_seconds: int = maxi(0, int(time_left))
	var minutes: int = total_seconds / 60
	var seconds: int = total_seconds % 60
	time_value_label.text = "%02d:%02d" % [minutes, seconds]
	lives_value_label.text = "%d / %d" % [remaining_lives, max_lives]

	if current_index + 1 < WINGS_ORDER.size():
		next_wing_id = WINGS_ORDER[current_index + 1]["id"]
		next_wing_button.text = "PRÓXIMA ALA (%s)  ▶" % WINGS_ORDER[current_index + 1]["wing"].to_upper()
	else:
		next_wing_id = ""
		next_wing_button.text = "CONCLUIR OPERAÇÃO  ▶"

	root_control.visible = true

	# Animação de entrada do cartão de vitória
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.92, 0.92)
	modal_card.modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(modal_card, "scale", Vector2.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_card, "modulate:a", 1.0, 0.18)


# Grava a ala concluída na lista de desbloqueadas e atualiza a última vacina liberada
func _save_victory_progress(wing_id: String) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	var unlocked_wings: Array[String] = []
	var saved_wings = config.get_value("progresso", "desbloqueadas", [])
	unlocked_wings.assign(saved_wings)

	if not unlocked_wings.has(wing_id):
		unlocked_wings.append(wing_id)

	config.set_value("progresso", "desbloqueadas", unlocked_wings)
	config.set_value("sessao", "ultima_vacina_desbloqueada", wing_id)
	config.save(SAVE_PATH)


# --- CALLBACKS DOS BOTÕES ---
# Avança para o briefing da próxima ala ou inicia o epílogo ao concluir a última fase
func _on_next_wing_pressed() -> void:
	get_tree().paused = false

	if not next_wing_id.is_empty():
		AudioManager.play_menu_music()
		var config := ConfigFile.new()
		config.load(SAVE_PATH)
		config.set_value("sessao", "ala_selecionada", next_wing_id)
		config.save(SAVE_PATH)
		get_tree().change_scene_to_file(SCENE_BRIEFING)
	elif ResourceLoader.exists(SCENE_EPILOGUE):
		AudioManager.play_ending_music()
		get_tree().change_scene_to_file(SCENE_EPILOGUE)
	else:
		AudioManager.play_menu_music()
		push_warning("Cena do Epílogo ainda não encontrada: " + SCENE_EPILOGUE)
		get_tree().change_scene_to_file(SCENE_STAGE_SELECT)


# Abre a Caderneta de Vacinação com a música de menu
func _on_notebook_pressed() -> void:
	get_tree().paused = false
	if ResourceLoader.exists(SCENE_NOTEBOOK):
		AudioManager.play_menu_music()
		get_tree().change_scene_to_file(SCENE_NOTEBOOK)
	else:
		push_warning("Cena da Caderneta ainda não criada: " + SCENE_NOTEBOOK)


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
