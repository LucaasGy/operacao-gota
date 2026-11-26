extends Control

# --- CONSTANTES ---
const SCENE_CREDITS := "res://screens/gamecredits/credits.tscn"
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const TAB_FONT_COLOR := Color("#1C262E")

# Capítulos exibidos sequencialmente no modal de epílogo
const EPILOGUE_CHAPTERS := [
	{
		"tab": "1. O Fim do Caos",
		"title": "1. O HOSPITAL RESPIRA NOVAMENTE",
		"image": "res://sprites/gamemenu/epilogo_aba1.png",
		"border_color": Color("#1976D2"),
		"text": "Com a última dose preparada na tenda de contenção, os patógenos perdem força e desaparecem dos corredores do [b]Hospital Central[/b]. Sem conseguir espalhar o pânico, os drones invasores recuam e as [color=#3B0086][b]nuvens de desinformação[/b][/color] finalmente se dissipam, devolvendo a luz e a segurança a todas as alas."
	},
	{
		"tab": "2. A Imunização",
		"title": "2. CADERNETA COMPLETA",
		"image": "res://sprites/gamemenu/epilogo_aba2.png",
		"border_color": Color("#008947"),
		"text": "Após atravessar os cinco setores em colapso, o estudante conclui sua jornada totalmente protegido. Da [color=#EC407A][b]BCG[/b][/color] à [color=#008947][b]COVID-19[/b][/color], cada seringa e ampola entregue transformou a vulnerabilidade em proteção real, provando que o [b]cuidado preventivo[/b] é o melhor escudo contra crises sanitárias."
	},
	{
		"tab": "3. Além do Jogo",
		"title": "3. A MISSÃO CONTINUA",
		"image": "res://sprites/gamemenu/epilogo_aba3.png",
		"border_color": Color("#00C853"),
		"text": "A Operação G.O.T.A. chegou ao fim, mas o aprendizado segue fora da tela. Em meio a boatos e notícias falsas, verificar [color=#1976D2][b]fontes científicas confiáveis[/b][/color] e manter a [color=#008947][b]caderneta de vacinação em dia[/b][/color] continua sendo o passo mais importante para proteger a si mesmo e toda a comunidade."
	}
]

# --- REFERÊNCIAS AOS NÓS ---
@onready var modal_card: PanelContainer = %ModalCard
@onready var step_indicator_label: Label = %StepIndicatorLabel
@onready var tabs_hbox: HBoxContainer = %TabsHBox
@onready var comic_image: TextureRect = %ComicImage
@onready var image_placeholder_label: Label = %ImagePlaceholderLabel
@onready var story_panel: PanelContainer = %StoryPanel
@onready var chapter_title_label: Label = %ChapterTitleLabel
@onready var story_text: RichTextLabel = %StoryText
@onready var prev_button: Button = %PrevButton
@onready var next_button: Button = %NextButton
@onready var confirm_button: Button = %ConfirmButton

# --- VARIÁVEIS DE ESTADO ---
var current_chapter: int = 0
var tab_buttons: Array[Button] = []
var _can_accept_keyboard: bool = false
var _texture_cache: Dictionary = {}


func _ready() -> void:
	get_tree().paused = false

	prev_button.pressed.connect(_on_prev_pressed)
	next_button.pressed.connect(_on_next_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)

	# Mantém o foco travado nos botões inferiores (Esquerda/Direita trocam capítulos diretamente)
	for btn: Button in [prev_button, next_button, confirm_button]:
		var self_path := btn.get_path()
		btn.focus_neighbor_top = self_path
		btn.focus_neighbor_bottom = self_path
		btn.focus_neighbor_left = self_path
		btn.focus_neighbor_right = self_path

	_build_tabs()
	_show_chapter(0)

	# Animação de entrada suave do cartão do epílogo
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.93, 0.93)
	modal_card.modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(modal_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_card, "modulate:a", 1.0, 0.18)

	# Breve atraso para ignorar o Enter/X residual vindo do botão "Concluir Operação"
	await get_tree().create_timer(0.15, true).timeout
	_can_accept_keyboard = true
	next_button.grab_focus()


# Carrega a textura e gera mipmaps em memória para evitar serrilhado ao redimensionar
func _load_texture_with_mipmaps(path: String) -> Texture2D:
	if _texture_cache.has(path):
		return _texture_cache[path]

	if not ResourceLoader.exists(path):
		return null

	var base_tex := load(path) as Texture2D
	if base_tex == null:
		return null

	var img := base_tex.get_image()
	if img != null:
		img.generate_mipmaps()
		var mipmap_tex := ImageTexture.create_from_image(img)
		_texture_cache[path] = mipmap_tex
		return mipmap_tex

	_texture_cache[path] = base_tex
	return base_tex


# Permite alternar capítulos diretamente com Esquerda/Direita ou L1/R1 no teclado e controle
func _input(event: InputEvent) -> void:
	if not _can_accept_keyboard or not is_visible_in_tree():
		return

	var step: int = 0
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_tab_next"):
		step = 1
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_tab_prev"):
		step = -1
	else:
		return

	var viewport := get_viewport()
	viewport.set_input_as_handled()

	var target_chapter: int = current_chapter + step
	if target_chapter >= 0 and target_chapter < EPILOGUE_CHAPTERS.size():
		var previous_focus := viewport.gui_get_focus_owner()
		_show_chapter(target_chapter)
		# Toca feedback sonoro apenas se o foco não mudou (caso contrário o AudioManager já toca)
		if viewport.gui_get_focus_owner() == previous_focus:
			AudioManager.play_sfx("ui_hover")


# Cria dinamicamente os botões de aba superiores correspondentes aos capítulos
func _build_tabs() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	tab_buttons.clear()

	for i in range(EPILOGUE_CHAPTERS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = EPILOGUE_CHAPTERS[i]["tab"].to_upper()
		btn.add_theme_font_size_override("font_size", 15)

		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)

		btn.pressed.connect(_show_chapter.bind(i))
		tabs_hbox.add_child(btn)
		tab_buttons.append(btn)


# Atualiza texto, botões de navegação, foco e ilustração para o capítulo escolhido
func _show_chapter(index: int) -> void:
	current_chapter = clampi(index, 0, EPILOGUE_CHAPTERS.size() - 1)
	var chapter: Dictionary = EPILOGUE_CHAPTERS[current_chapter]

	step_indicator_label.text = "CAPÍTULO %d / %d" % [current_chapter + 1, EPILOGUE_CHAPTERS.size()]
	chapter_title_label.text = chapter["title"]
	chapter_title_label.add_theme_color_override("font_color", chapter["border_color"])
	story_text.text = "[fill]" + chapter["text"] + "[/fill]"

	var story_style := story_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if story_style != null:
		story_style.border_color = chapter["border_color"]

	# Destaca visualmente a aba ativa e aplica estilo neutro nas demais
	for i in range(tab_buttons.size()):
		var btn := tab_buttons[i]
		var tab_style := StyleBoxFlat.new()
		tab_style.set_corner_radius_all(8)
		tab_style.border_width_left = 2
		tab_style.border_width_top = 2
		tab_style.border_width_right = 2
		tab_style.border_width_bottom = 4

		if i == current_chapter:
			tab_style.bg_color = Color("#BBDEFB")
			tab_style.border_color = Color("#1976D2")
		else:
			tab_style.bg_color = Color("#ECEFF1")
			tab_style.border_color = Color("#90A4AE")

		var hover_style := tab_style.duplicate()
		if i != current_chapter:
			hover_style.bg_color = Color("#E3F2FD")

		btn.add_theme_stylebox_override("normal", tab_style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.add_theme_stylebox_override("focus", tab_style)

	prev_button.disabled = (current_chapter == 0)
	var is_last_chapter := (current_chapter == EPILOGUE_CHAPTERS.size() - 1)
	next_button.visible = not is_last_chapter
	confirm_button.visible = is_last_chapter

	# Recupera o foco no botão de ação principal caso o botão focado tenha sido ocultado ou desabilitado
	if _can_accept_keyboard:
		var action_button: Button = confirm_button if is_last_chapter else next_button
		var focused := get_viewport().gui_get_focus_owner()
		var lost_focus := (
			focused == null
			or not focused.is_visible_in_tree()
			or (focused is BaseButton and (focused as BaseButton).disabled)
		)
		if lost_focus:
			action_button.grab_focus()

	var image_path: String = chapter["image"]
	var tex := _load_texture_with_mipmaps(image_path)
	if tex != null:
		comic_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		comic_image.texture = tex
		image_placeholder_label.visible = false
	else:
		comic_image.texture = null
		image_placeholder_label.text = "Espaço reservado para ilustração\n(%s)" % image_path.get_file()
		image_placeholder_label.visible = true


# Retrocede para o capítulo anterior do epílogo
func _on_prev_pressed() -> void:
	_show_chapter(current_chapter - 1)


# Avança para o próximo capítulo do epílogo
func _on_next_pressed() -> void:
	_show_chapter(current_chapter + 1)


# Ativa o modo encerramento dos Créditos e avança para a tela final
func _on_confirm_pressed() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("sessao", "creditos_encerramento", true)
	config.save(SAVE_PATH)

	if ResourceLoader.exists(SCENE_CREDITS):
		get_tree().change_scene_to_file(SCENE_CREDITS)
	else:
		push_warning("Cena de Créditos não encontrada: " + SCENE_CREDITS)
		get_tree().change_scene_to_file(SCENE_MAIN_MENU)
