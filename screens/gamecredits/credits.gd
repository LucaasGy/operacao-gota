extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"

const BLOCOS_CREDITOS := [
	{
		"titulo": "EQUIPE DE DESENVOLVIMENTO",
		"cor": Color("#1976D2"),
		"itens": [
			"[b]Diogo dos Santos de Jesus[/b] — Programação, Arquitetura de Sistemas, Design de UI e Roteiro Educacional",
			"[b]Lucas Gabriel Cerqueira[/b] — Programação, Mecânicas de Gameplay, Level Design e Integração"
		]
	},
	{
		"titulo": "CONTEXTO ACADÊMICO",
		"cor": Color("#008947"),
		"itens": [
			"[b]Projeto Educacional:[/b] Operação G.O.T.A. — Guia, Orientação, Tratamento e Autoproteção",
			"[b]Instituição:[/b] Universidade Estadual de Feira de Santana (UEFS)",
			"[b]Objetivo:[/b] Combate à desinformação científica e conscientização sobre o Programa Nacional de Imunizações (PNI)"
		]
	},
	{
		"titulo": "FONTES CIENTÍFICAS E REFERÊNCIAS",
		"cor": Color("#EC407A"),
		"itens": [
			"[b]Ministério da Saúde (Brasil)[/b] — Calendário Nacional de Vacinação e notas técnicas",
			"[b]Fundação Oswaldo Cruz (Fiocruz)[/b] — Informações históricas e imunobiológicos (BCG, Febre Amarela 17DD)",
			"[b]Organização Mundial da Saúde (OMS / OPAS)[/b] — Diretrizes globais de imunização e combate a fake news"
		]
	},
	{
		"titulo": "TECNOLOGIAS, ARTE E ÁUDIO",
		"cor": Color("#7B1FA2"),
		"itens": [
			"[b]Motor Gráfico:[/b] Godot Engine 4.x (GDScript)",
			"[b]Artes, Sprites e Ilustrações:[/b] Recursos visuais gerados e adaptados com auxílio de Inteligência Artificial",
			"[b]Áudio e Trilha Sonora:[/b] Composições geradas com auxílio de Inteligência Artificial e efeitos sonoros"
		]
	}
]

@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var credits_scroll: ScrollContainer = %CreditsScroll
@onready var sections_vbox: VBoxContainer = %SectionsVBox

func _ready() -> void:
	get_tree().paused = false
	
	%BackButton.pressed.connect(_on_back_pressed)
	_construir_blocos_creditos()
	
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)
	
	await get_tree().process_frame
	%BackButton.grab_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_DOWN:
			credits_scroll.scroll_vertical += 48
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_UP:
			credits_scroll.scroll_vertical = max(0, credits_scroll.scroll_vertical - 48)
			get_viewport().set_input_as_handled()

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _construir_blocos_creditos() -> void:
	for child in sections_vbox.get_children():
		child.queue_free()
	
	for bloco in BLOCOS_CREDITOS:
		var card := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = Color("#F5F9FC")
		style.border_width_left = 6
		style.border_width_top = 1
		style.border_width_right = 1
		style.border_width_bottom = 2
		style.border_color = bloco["cor"]
		style.set_corner_radius_all(8)
		style.content_margin_left = 14
		style.content_margin_top = 10
		style.content_margin_right = 14
		style.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", style)
		
		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 6)
		card.add_child(vbox)
		
		var titulo := Label.new()
		titulo.text = bloco["titulo"]
		titulo.add_theme_font_size_override("font_size", 16)
		titulo.add_theme_color_override("font_color", bloco["cor"])
		vbox.add_child(titulo)
		
		for item_texto: String in bloco["itens"]:
			var rtl := RichTextLabel.new()
			rtl.bbcode_enabled = true
			rtl.fit_content = true
			rtl.scroll_active = false
			rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rtl.add_theme_font_size_override("normal_font_size", 15)
			rtl.add_theme_font_size_override("bold_font_size", 15)
			rtl.add_theme_color_override("default_color", Color("#1C262E"))
			rtl.text = "•  " + item_texto
			vbox.add_child(rtl)
		
		sections_vbox.add_child(card)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
