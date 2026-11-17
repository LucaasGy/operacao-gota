extends Control

const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const TAB_FONT_COLOR := Color("#1C262E")

const CAPITULOS_PROLOGO := [
	{
		"aba": "1. A Chegada",
		"titulo": "1. A CHEGADA AO HOSPITAL",
		"imagem": "res://sprites/gamemenu/prologo_aba1.png",
		"cor_borda": Color("#1976D2"),
		"texto": "Um jovem estudante vai ao hospital para atualizar sua [b]caderneta de vacinação[/b]. Mas, ao chegar, encontra a recepção vazia e sinais de destruição. O local foi invadido por um [color=#E53935][b]grupo extremista e negacionista[/b][/color]!"
	},
	{
		"aba": "2. A Invasão",
		"titulo": "2. INVASÃO E CAOS NAS ALAS",
		"imagem": "res://sprites/gamemenu/prologo_aba2.png",
		"cor_borda": Color("#E53935"),
		"texto": "Os invasores depredaram laboratórios e quebraram frascos de contenção, liberando [color=#E53935][b]vírus e bactérias[/b][/color] pelos corredores. Drones patrulham o hospital transmitindo uma nuvem de notícias falsas, espalhando [color=#3B0086][b]desinformação[/b][/color] e provocando pânico. Em meio ao caos, seringas e ampolas acabam espalhadas pelas alas."
	},
	{
		"aba": "3. A Missão",
		"titulo": "3. PROTEGER E IMUNIZAR",
		"imagem": "res://sprites/gamemenu/prologo_aba3.png",
		"cor_borda": Color("#00C853"),
		"texto": "Protegido com seu [color=#008947][b]EPI[/b][/color] e mantendo distância dos patógenos e das nuvens de desinformação, o estudante precisa percorrer as alas do hospital, coletar as [b]seringas e ampolas[/b] nas salas seguras e levá-las à tenda de contenção para preparar suas doses e garantir sua própria imunização. Em meio ao caos, buscar informações em fontes seguras será fundamental!"
	}
]

@onready var modal_card: PanelContainer = %ModalCard
@onready var step_indicator_label: Label = %StepIndicatorLabel
@onready var tabs_hbox: HBoxContainer = %TabsHBox
@onready var comic_image: TextureRect = %ComicImage
@onready var story_panel: PanelContainer = %StoryPanel
@onready var chapter_title_label: Label = %ChapterTitleLabel
@onready var story_text: RichTextLabel = %StoryText
@onready var dont_show_checkbox: CheckBox = %DontShowCheckBox
@onready var prev_button: Button = %PrevButton
@onready var next_button: Button = %NextButton
@onready var confirm_button: Button = %ConfirmButton

var capitulo_atual: int = 0
var botoes_abas: Array[Button] = []
var _pode_aceitar_teclado: bool = false

func _ready() -> void:
	prev_button.pressed.connect(_on_prev_pressed)
	next_button.pressed.connect(_on_next_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)
	
	_construir_abas()
	_exibir_capitulo(0)
	
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.93, 0.93)
	modal_card.modulate.a = 0.0
	
	var tw := create_tween().set_parallel(true)
	tw.tween_property(modal_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(modal_card, "modulate:a", 1.0, 0.18)
	
	await get_tree().create_timer(0.15, true).timeout
	_pode_aceitar_teclado = true
	next_button.grab_focus()

func _input(event: InputEvent) -> void:
	if not _pode_aceitar_teclado or not is_visible_in_tree():
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			if get_viewport().gui_get_focus_owner() == dont_show_checkbox:
				return
			
			get_viewport().set_input_as_handled()
			if capitulo_atual < CAPITULOS_PROLOGO.size() - 1:
				_on_next_pressed()
			else:
				_on_confirm_pressed()
		
		elif event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			if capitulo_atual < CAPITULOS_PROLOGO.size() - 1:
				_on_next_pressed()
		
		elif event.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			if capitulo_atual > 0:
				_on_prev_pressed()

func _construir_abas() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	botoes_abas.clear()
	
	for i in range(CAPITULOS_PROLOGO.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = CAPITULOS_PROLOGO[i]["aba"].to_upper()
		btn.add_theme_font_size_override("font_size", 15)
		
		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)
		
		btn.pressed.connect(_exibir_capitulo.bind(i))
		tabs_hbox.add_child(btn)
		botoes_abas.append(btn)

func _exibir_capitulo(indice: int) -> void:
	capitulo_atual = clampi(indice, 0, CAPITULOS_PROLOGO.size() - 1)
	var cap: Dictionary = CAPITULOS_PROLOGO[capitulo_atual]
	
	step_indicator_label.text = "CAPÍTULO %d / %d" % [capitulo_atual + 1, CAPITULOS_PROLOGO.size()]
	chapter_title_label.text = cap["titulo"]
	chapter_title_label.add_theme_color_override("font_color", cap["cor_borda"])
	story_text.text = "[fill]" + cap["texto"] + "[/fill]"
	
	var style_story := story_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if style_story:
		style_story.border_color = cap["cor_borda"]
	
	var caminho_img: String = cap["imagem"]
	if ResourceLoader.exists(caminho_img):
		comic_image.texture = load(caminho_img)
	
	for i in range(botoes_abas.size()):
		var btn := botoes_abas[i]
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 4
		
		if i == capitulo_atual:
			style.bg_color = Color("#BBDEFB")
			style.border_color = Color("#1976D2")
		else:
			style.bg_color = Color("#ECEFF1")
			style.border_color = Color("#90A4AE")
		
		var style_hov := style.duplicate()
		if i != capitulo_atual:
			style_hov.bg_color = Color("#E3F2FD")
		
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style_hov)
		btn.add_theme_stylebox_override("pressed", style_hov)
		btn.add_theme_stylebox_override("focus", style)
	
	prev_button.disabled = (capitulo_atual == 0)
	var eh_ultimo := (capitulo_atual == CAPITULOS_PROLOGO.size() - 1)
	next_button.visible = not eh_ultimo
	confirm_button.visible = eh_ultimo
	
	if _pode_aceitar_teclado:
		if eh_ultimo:
			confirm_button.grab_focus()
		else:
			next_button.grab_focus()

func _on_prev_pressed() -> void:
	_exibir_capitulo(capitulo_atual - 1)

func _on_next_pressed() -> void:
	_exibir_capitulo(capitulo_atual + 1)

func _on_confirm_pressed() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("config", "pular_prologo", dont_show_checkbox.button_pressed)
	config.save(SAVE_PATH)
	
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)
