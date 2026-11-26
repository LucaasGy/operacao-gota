extends Control

# --- CONSTANTES ---
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const TAB_FONT_COLOR := Color("#1C262E")

# Capítulos exibidos sequencialmente no modal de prólogo
const PROLOGUE_CHAPTERS := [
	{
		"tab": "1. A Chegada",
		"title": "1. A CHEGADA AO HOSPITAL",
		"image": "res://sprites/gamemenu/prologo_aba1.png",
		"border_color": Color("#1976D2"),
		"text": "Um jovem estudante vai ao hospital para atualizar sua [b]caderneta de vacinação[/b]. Mas, ao chegar, encontra a recepção vazia e sinais de destruição. O local foi invadido por um [color=#E53935][b]grupo extremista e negacionista[/b][/color]!"
	},
	{
		"tab": "2. A Invasão",
		"title": "2. INVASÃO E CAOS NAS ALAS",
		"image": "res://sprites/gamemenu/prologo_aba2.png",
		"border_color": Color("#E53935"),
		"text": "Os invasores depredaram laboratórios e quebraram frascos de contenção, liberando [color=#E53935][b]vírus e bactérias[/b][/color] pelos corredores. Drones patrulham o hospital transmitindo uma nuvem de notícias falsas, espalhando [color=#3B0086][b]desinformação[/b][/color] e provocando pânico. Em meio ao caos, seringas e ampolas acabam espalhadas pelas alas."
	},
	{
		"tab": "3. A Missão",
		"title": "3. PROTEGER E IMUNIZAR",
		"image": "res://sprites/gamemenu/prologo_aba3.png",
		"border_color": Color("#00C853"),
		"text": "Protegido com seu [color=#008947][b]EPI[/b][/color] e mantendo distância dos patógenos e das nuvens de desinformação, o estudante precisa percorrer as alas do hospital, coletar as [b]seringas e ampolas[/b] nas salas seguras e levá-las à tenda de contenção para preparar suas doses e garantir sua própria imunização. Em meio ao caos, buscar informações em fontes seguras será fundamental!"
	}
]

# --- REFERÊNCIAS AOS NÓS ---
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

# --- VARIÁVEIS DE ESTADO ---
var current_chapter: int = 0
var tab_buttons: Array[Button] = []
var _can_accept_keyboard: bool = false
var _texture_cache: Dictionary = {}


func _ready() -> void:
	prev_button.pressed.connect(_on_prev_pressed)
	next_button.pressed.connect(_on_next_pressed)
	confirm_button.pressed.connect(_on_confirm_pressed)

	# Configura os vizinhos fixos da barra inferior para manter o foco contido no modal
	dont_show_checkbox.focus_neighbor_left = dont_show_checkbox.get_path()
	dont_show_checkbox.focus_neighbor_top = dont_show_checkbox.get_path()
	dont_show_checkbox.focus_neighbor_bottom = dont_show_checkbox.get_path()

	prev_button.focus_neighbor_top = prev_button.get_path()
	prev_button.focus_neighbor_bottom = prev_button.get_path()

	for btn: Button in [next_button, confirm_button]:
		var self_path := btn.get_path()
		btn.focus_neighbor_right = self_path
		btn.focus_neighbor_top = self_path
		btn.focus_neighbor_bottom = self_path

	_build_tabs()
	_show_chapter(0)

	# Animação de entrada suave do cartão do prólogo
	modal_card.pivot_offset = modal_card.size * 0.5
	modal_card.scale = Vector2(0.93, 0.93)
	modal_card.modulate.a = 0.0

	var tween := create_tween().set_parallel(true)
	tween.tween_property(modal_card, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(modal_card, "modulate:a", 1.0, 0.18)

	# Breve atraso para ignorar o Enter residual vindo do clique em "Jogar" no menu principal
	await get_tree().create_timer(0.15, true).timeout
	_can_accept_keyboard = true
	next_button.grab_focus()


# Gerencia a troca direta de capítulos com L1 / R1 e libera os direcionais para os botões inferiores
func _input(event: InputEvent) -> void:
	if not _can_accept_keyboard or not is_visible_in_tree():
		return

	var step: int = 0
	if event.is_action_pressed("ui_tab_next"):
		step = 1
	elif event.is_action_pressed("ui_tab_prev"):
		step = -1
	else:
		return

	var viewport := get_viewport()
	viewport.set_input_as_handled()

	var target_chapter: int = current_chapter + step
	if target_chapter >= 0 and target_chapter < PROLOGUE_CHAPTERS.size():
		var previous_focus := viewport.gui_get_focus_owner()
		_show_chapter(target_chapter)
		# Toca som manualmente apenas se o foco não mudou (evita duplicação com grab_focus)
		if viewport.gui_get_focus_owner() == previous_focus:
			AudioManager.play_sfx("ui_hover")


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


# Cria dinamicamente os botões de aba superiores correspondentes aos capítulos
func _build_tabs() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	tab_buttons.clear()

	for i in range(PROLOGUE_CHAPTERS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 42)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = PROLOGUE_CHAPTERS[i]["tab"].to_upper()
		btn.add_theme_font_size_override("font_size", 15)

		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)

		btn.pressed.connect(_show_chapter.bind(i))
		tabs_hbox.add_child(btn)
		tab_buttons.append(btn)


# Atualiza texto, botões de navegação, vizinhos de foco e ilustração para o capítulo escolhido
func _show_chapter(index: int) -> void:
	current_chapter = clampi(index, 0, PROLOGUE_CHAPTERS.size() - 1)
	var chapter: Dictionary = PROLOGUE_CHAPTERS[current_chapter]

	step_indicator_label.text = "CAPÍTULO %d / %d" % [current_chapter + 1, PROLOGUE_CHAPTERS.size()]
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
	var is_last_chapter := (current_chapter == PROLOGUE_CHAPTERS.size() - 1)
	next_button.visible = not is_last_chapter
	confirm_button.visible = is_last_chapter

	# Amarra os vizinhos horizontais da barra inferior para alcançar "Não mostrar novamente"
	var action_button: Button = confirm_button if is_last_chapter else next_button
	if prev_button.disabled:
		dont_show_checkbox.focus_neighbor_right = action_button.get_path()
		action_button.focus_neighbor_left = dont_show_checkbox.get_path()
	else:
		dont_show_checkbox.focus_neighbor_right = prev_button.get_path()
		prev_button.focus_neighbor_left = dont_show_checkbox.get_path()
		prev_button.focus_neighbor_right = action_button.get_path()
		action_button.focus_neighbor_left = prev_button.get_path()

	# Move o foco para o botão principal apenas se o botão focado ficou oculto ou desabilitado
	if _can_accept_keyboard:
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


# --- CALLBACKS DOS BOTÕES ---
# Retrocede para o capítulo anterior do prólogo
func _on_prev_pressed() -> void:
	_show_chapter(current_chapter - 1)


# Avança para o próximo capítulo do prólogo
func _on_next_pressed() -> void:
	_show_chapter(current_chapter + 1)


# Salva a preferência de pular o prólogo e segue para o Mapa de Infiltração
func _on_confirm_pressed() -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("config", "pular_prologo", dont_show_checkbox.button_pressed)
	config.save(SAVE_PATH)

	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)
