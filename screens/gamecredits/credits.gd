extends Control

# --- CONSTANTES ---
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const SCROLL_SPEED: float = 450.0

# Blocos de conteúdo exibidos na tela de créditos
const CREDIT_BLOCKS := [
	{
		"title": "EQUIPE DE DESENVOLVIMENTO",
		"color": Color("#1976D2"),
		"items": [
			"[b]Diogo dos Santos de Jesus:[/b] Programação, Arquitetura de Sistemas, Design de UI e Roteiro Educacional",
			"[b]Lucas Gabriel Cerqueira:[/b] Programação, Mecânicas de Gameplay, Level Design e Integração"
		]
	},
	{
		"title": "CONTEXTO ACADÊMICO",
		"color": Color("#008947"),
		"items": [
			"[b]Projeto Educacional:[/b] Operação G.O.T.A. — Guia, Orientação, Tratamento e Autoproteção",
			"[b]Instituição:[/b] Universidade Estadual de Feira de Santana (UEFS)",
			"[b]Objetivo:[/b] Combate à desinformação científica e conscientização sobre o Programa Nacional de Imunizações (PNI)"
		]
	},
	{
		"title": "FONTES CIENTÍFICAS E REFERÊNCIAS",
		"color": Color("#EC407A"),
		"items": [
			"[b]Ministério da Saúde (Brasil):[/b] Calendário Nacional de Vacinação e notas técnicas",
			"[b]Fundação Oswaldo Cruz (Fiocruz):[/b] Informações históricas e imunobiológicos (BCG, Febre Amarela 17DD)",
			"[b]Organização Mundial da Saúde (OMS / OPAS):[/b] Diretrizes globais de imunização e combate a fake news"
		]
	},
	{
		"title": "TECNOLOGIAS, ARTE E ÁUDIO",
		"color": Color("#7B1FA2"),
		"items": [
			"[b]Motor Gráfico:[/b] Godot Engine 4.x (GDScript)",
			"[b]Artes, Sprites e Ilustrações:[/b] Recursos visuais gerados e adaptados com auxílio de Inteligência Artificial",
			"[b]Áudio e Trilha Sonora:[/b] Composições geradas com auxílio de Inteligência Artificial e efeitos sonoros"
		]
	}
]

# Bloco extra exibido apenas quando a tela de créditos é aberta ao concluir a campanha
const ENDING_THANK_YOU_BLOCK := {
	"title": "OBRIGADO POR JOGAR!",
	"color": Color("#F57C00"),
	"use_bullets": false,
	"items": [
		"Parabéns por concluir a [b]Operação G.O.T.A.[/b] e ajudar a restaurar o Hospital Central! Agradecemos por embarcar nesta jornada conosco",
		"Sua [b]Caderneta de Vacinação[/b] agora está 100% desbloqueada no Menu Principal para consulta livre e todas as alas seguem abertas caso queira melhorar seu tempo ou testar novos desafios"
	]
}

# --- REFERÊNCIAS AOS NÓS ---
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var credits_scroll: ScrollContainer = %CreditsScroll
@onready var sections_vbox: VBoxContainer = %SectionsVBox
@onready var back_button: Button = %BackButton

# --- VARIÁVEIS DE ESTADO ---
var _is_ending_mode: bool = false


func _ready() -> void:
	get_tree().paused = false

	_is_ending_mode = _consume_ending_mode_flag()
	if _is_ending_mode:
		back_button.text = "MENU PRINCIPAL"
		back_button.custom_minimum_size.x = maxf(back_button.custom_minimum_size.x, 190.0)

	back_button.pressed.connect(_on_back_pressed)
	_build_credit_blocks(_is_ending_mode)

	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)

	# Aguarda um frame para garantir que a interface esteja pronta antes de focar o botão superior
	await get_tree().process_frame
	back_button.grab_focus()


# Rola suavemente a tela de créditos enquanto Cima/Baixo estiverem pressionados no teclado ou controle
func _process(delta: float) -> void:
	var scroll_axis := Input.get_axis("ui_up", "ui_down")
	if not is_zero_approx(scroll_axis):
		var step := scroll_axis * SCROLL_SPEED * delta
		if absf(step) < 1.0:
			step = signf(step)
		credits_scroll.scroll_vertical = maxi(0, credits_scroll.scroll_vertical + int(step))


# Consome Cima/Baixo para impedir movimentação indesejada de foco durante a rolagem
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_up", true):
		get_viewport().set_input_as_handled()


# Lê e limpa a flag de encerramento para não alterar acessos futuros pelo Menu Principal
func _consume_ending_mode_flag() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return false

	var is_ending := bool(config.get_value("sessao", "creditos_encerramento", false))
	if is_ending:
		config.set_value("sessao", "creditos_encerramento", false)
		config.save(SAVE_PATH)

	return is_ending


# Reposiciona e ajusta a largura do emissor de partículas conforme o tamanho da janela
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# Instancia dinamicamente os cartões de créditos (e o agradecimento final no modo encerramento)
func _build_credit_blocks(include_ending_thanks: bool = false) -> void:
	for child in sections_vbox.get_children():
		child.queue_free()

	for block in CREDIT_BLOCKS:
		sections_vbox.add_child(_create_credit_card(block))

	if include_ending_thanks:
		sections_vbox.add_child(_create_credit_card(ENDING_THANK_YOU_BLOCK))


# Constrói um cartão estilizado de créditos a partir de um dicionário de dados
func _create_credit_card(block: Dictionary) -> PanelContainer:
	var card := PanelContainer.new()
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("#F5F9FC")
	card_style.border_width_left = 6
	card_style.border_width_top = 1
	card_style.border_width_right = 1
	card_style.border_width_bottom = 2
	card_style.border_color = block["color"]
	card_style.set_corner_radius_all(8)
	card_style.content_margin_left = 14
	card_style.content_margin_top = 10
	card_style.content_margin_right = 14
	card_style.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", card_style)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var title_label := Label.new()
	title_label.text = block["title"]
	title_label.add_theme_font_size_override("font_size", 16)
	title_label.add_theme_color_override("font_color", block["color"])
	vbox.add_child(title_label)

	var use_bullets: bool = block.get("use_bullets", true)
	for item_text: String in block["items"]:
		var item_label := RichTextLabel.new()
		item_label.bbcode_enabled = true
		item_label.fit_content = true
		item_label.scroll_active = false
		item_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_label.add_theme_font_size_override("normal_font_size", 15)
		item_label.add_theme_font_size_override("bold_font_size", 15)
		item_label.add_theme_color_override("default_color", Color("#1C262E"))
		item_label.text = ("•  " + item_text) if use_bullets else item_text
		vbox.add_child(item_label)

	return card


# Retorna ao Menu Principal, restaurando a trilha dos menus caso tenha vindo do encerramento
func _on_back_pressed() -> void:
	if _is_ending_mode:
		AudioManager.play_menu_music()
	get_tree().change_scene_to_file(SCENE_MAIN_MENU) 
