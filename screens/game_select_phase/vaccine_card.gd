extends Control

const SCENE_MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const VACINAS_DB := [
	{
		"id": "bcg",
		"nome": "VACINA BCG",
		"doenca_alvo": "Tuberculose",
		"ala": "Ala 01",
		"cor": Color("#8E24AA"),
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "[b]Criação:[/b] 1921 (Calmette e Guérin).\n\n[b]Tipo:[/b] Bactéria viva atenuada ([i]Mycobacterium bovis[/i]).\n\n[b]Aplicação:[/b] Dose única intradérmica ao nascer."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "[b]Agente:[/b] [i]Mycobacterium tuberculosis[/i] (Bacilo de Koch).\n\n[b]Características:[/b] Bactéria aeróbica de parede celular resistente."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "[b]Transmissão:[/b] Via aérea (tosse, espirro e fala).\n\n[b]Sintomas:[/b] Tosse persistente, febre vespertina e suor noturno. Previne meningite tuberculosa."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]FAKE:[/b][/color] \"Sem cicatriz no braço a vacina não funcionou.\"\n\n[color=#008947][b]FATO:[/b][/color] A imunidade ocorre mesmo sem cicatriz; não é necessário revacinar."
			}
		]
	},
	{
		"id": "febre_amarela",
		"nome": "FEBRE AMARELA",
		"doenca_alvo": "Febre Amarela",
		"ala": "Ala 02",
		"cor": Color("#FFCA28"),
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "[b]Criação:[/b] 1937 (cepa 17D).\n\n[b]Tipo:[/b] Vírus vivo atenuado.\n\n[b]Aplicação:[/b] Dose única a partir dos 9 meses de idade."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "[b]Agente:[/b] Vírus da Febre Amarela ([i]Orthoflavivirus[/i]).\n\n[b]Características:[/b] Arbovírus envelopado de RNA."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "[b]Transmissão:[/b] Picada de mosquitos ([i]Haemagogus[/i], [i]Sabethes[/i] e [i]Aedes aegypti[/i]).\n\n[b]Sintomas:[/b] Febre súbita, icterícia (pele amarelada), hemorragias e insuficiência hepática."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]FAKE:[/b][/color] \"A vacina altera o DNA humano e causa a doença.\"\n\n[color=#008947][b]FATO:[/b][/color] O vírus é atenuado e seu RNA não entra no núcleo das células humanas."
			}
		]
	},
	{
		"id": "hepatite_b",
		"nome": "HEPATITE B",
		"doenca_alvo": "Hepatite Tipo B",
		"ala": "Ala 03",
		"cor": Color("#E53935"),
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "[b]Criação:[/b] 1986 (recombinante).\n\n[b]Tipo:[/b] Engenharia genética (apenas proteína de superfície HBsAg).\n\n[b]Aplicação:[/b] Ao nascer + reforços na Pentavalente."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "[b]Agente:[/b] Vírus da Hepatite B (HBV).\n\n[b]Características:[/b] Vírus envelopado de DNA que ataca os hepatócitos (fígado)."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "[b]Transmissão:[/b] Sangue contaminado, via sexual e de mãe para filho no parto.\n\n[b]Sintomas:[/b] Muitas vezes silenciosa; pode evoluir para cirrose e câncer de fígado."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]FAKE:[/b][/color] \"Recém-nascidos não precisam dessa vacina.\"\n\n[color=#008947][b]FATO:[/b][/color] A dose ao nascer impede a transmissão vertical durante o parto."
			}
		]
	},
	{
		"id": "triplice_viral",
		"nome": "TRÍPLICE VIRAL",
		"doenca_alvo": "Sarampo, Caxumba e Rubéola",
		"ala": "Ala 04",
		"cor": Color("#2196F3"),
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "[b]Criação:[/b] 1971 (Maurice Hilleman).\n\n[b]Tipo:[/b] Vacina combinada de vírus vivos atenuados.\n\n[b]Aplicação:[/b] Duas doses na infância (12 e 15 meses)."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "[b]Agentes:[/b] Vírus do Sarampo, Caxumba e Rubéola.\n\n[b]Características:[/b] Vírus de RNA altamente contagiosos por via respiratória."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "[b]Transmissão:[/b] Gotículas respiratórias e aerossóis suspensos no ar.\n\n[b]Sintomas:[/b] Febre alta, manchas vermelhas na pele, pneumonia e encefalite."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]FAKE:[/b][/color] \"A Tríplice Viral causa autismo.\"\n\n[color=#008947][b]FATO:[/b][/color] Estudo de 1998 foi fraudado e retratado; pesquisas com milhões de crianças provam segurança total."
			}
		]
	},
	{
		"id": "covid19",
		"nome": "COVID-19",
		"doenca_alvo": "SRAG / SARS-CoV-2",
		"ala": "Ala 05",
		"cor": Color("#43A047"),
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "[b]Criação:[/b] 2020.\n\n[b]Tipo:[/b] RNA mensageiro (mRNA), vetor viral ou vírus inativado.\n\n[b]Aplicação:[/b] Esquema primário + reforços periódicos."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "[b]Agente:[/b] Coronavírus SARS-CoV-2.\n\n[b]Características:[/b] Vírus de RNA com proteína Spike (S) que se liga aos receptores ACE2."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "[b]Transmissão:[/b] Gotículas e aerossóis respiratórios.\n\n[b]Sintomas:[/b] Febre, tosse seca, falta de ar e síndrome respiratória aguda grave."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]FAKE:[/b][/color] \"Vacinas de mRNA contêm microchips ou causam magnetismo.\"\n\n[color=#008947][b]FATO:[/b][/color] Contêm apenas material biológico e lipídios aprovados em testes clínicos rigorosos."
			}
		]
	}
]

@onready var vaccine_grid: VBoxContainer = %VaccineGrid
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var subtitle_label: Label = %SubtitleLabel

@onready var color_badge: ColorRect = %ColorBadge
@onready var vaccine_name_label: Label = %VaccineNameLabel
@onready var target_disease_label: Label = %TargetDiseaseLabel
@onready var immunized_stamp: Label = %ImmunizedStamp

@onready var prev_button: Button = %PrevButton
@onready var next_button: Button = %NextButton
@onready var section_title_label: Label = %SectionTitleLabel
@onready var dots_label: Label = %DotsLabel

@onready var vertical_scroll: ScrollContainer = %VerticalScroll
@onready var content_text: RichTextLabel = %ContentText

var vacinas_desbloqueadas: Array[String] = []
var vacina_selecionada_idx: int = 0
var pagina_atual_idx: int = 0

func _ready() -> void:
	get_tree().paused = false
	
	%BackButton.pressed.connect(_on_back_pressed)
	prev_button.pressed.connect(_on_prev_page)
	next_button.pressed.connect(_on_next_page)
	
	_carregar_progresso()
	_construir_grade_vacinas()
	_selecionar_vacina(0)
	
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _carregar_progresso() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		var salvas = config.get_value("progresso", "desbloqueadas", ["bcg", "febre_amarela"])
		vacinas_desbloqueadas.assign(salvas)
	else:
		vacinas_desbloqueadas = ["bcg", "febre_amarela"]
		_salvar_progresso()

func _salvar_progresso() -> void:
	var config := ConfigFile.new()
	config.set_value("progresso", "desbloqueadas", vacinas_desbloqueadas)
	config.save(SAVE_PATH)

static func registrar_vacina_concluida(id_vacina: String) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	var lista: Array = config.get_value("progresso", "desbloqueadas", ["bcg", "febre_amarela"])
	if not lista.has(id_vacina):
		lista.append(id_vacina)
		config.set_value("progresso", "desbloqueadas", lista)
		config.save(SAVE_PATH)

func _construir_grade_vacinas() -> void:
	for child in vaccine_grid.get_children():
		child.queue_free()
	
	var total_desbloqueadas := 0
	
	for i in range(VACINAS_DB.size()):
		var dados: Dictionary = VACINAS_DB[i]
		var desbloqueada := vacinas_desbloqueadas.has(dados["id"])
		if desbloqueada:
			total_desbloqueadas += 1
		
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 18)
		
		if desbloqueada:
			btn.text = "  ✓  " + dados["nome"]
			btn.add_theme_color_override("font_color", Color("#222222"))
			btn.add_theme_color_override("font_hover_color", Color("#222222"))
			btn.add_theme_color_override("font_focus_color", Color("#222222"))
			btn.add_theme_color_override("font_pressed_color", Color("#222222"))
			
			var style_norm := StyleBoxFlat.new()
			style_norm.bg_color = Color(1, 1, 1, 0.98)
			style_norm.border_width_left = 8
			style_norm.border_width_top = 2
			style_norm.border_width_right = 2
			style_norm.border_width_bottom = 3
			style_norm.border_color = dados["cor"]
			style_norm.set_corner_radius_all(6)
			style_norm.content_margin_left = 10
			
			var style_hov := style_norm.duplicate()
			style_hov.bg_color = Color("#00E676")
			
			btn.add_theme_stylebox_override("normal", style_norm)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("focus", style_hov)
		else:
			btn.text = "  ?  BLOQUEADA (" + dados["ala"] + ")"
			btn.add_theme_color_override("font_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_hover_color", Color("#FFFFFF"))
			
			var style_lock := StyleBoxFlat.new()
			style_lock.bg_color = Color("#263238")
			style_lock.border_width_left = 8
			style_lock.border_width_top = 2
			style_lock.border_width_right = 2
			style_lock.border_width_bottom = 3
			style_lock.border_color = Color("#546E7A")
			style_lock.set_corner_radius_all(6)
			style_lock.content_margin_left = 10
			
			var style_lock_hov := style_lock.duplicate()
			style_lock_hov.bg_color = Color("#37474F")
			
			btn.add_theme_stylebox_override("normal", style_lock)
			btn.add_theme_stylebox_override("hover", style_lock_hov)
			btn.add_theme_stylebox_override("focus", style_lock_hov)
		
		btn.pressed.connect(_selecionar_vacina.bind(i))
		vaccine_grid.add_child(btn)
	
	subtitle_label.text = "IMUNIZAÇÃO: %d / %d DESBLOQUEADAS" % [total_desbloqueadas, VACINAS_DB.size()]

func _selecionar_vacina(indice: int) -> void:
	vacina_selecionada_idx = indice
	pagina_atual_idx = 0
	_atualizar_pagina()

func _atualizar_pagina() -> void:
	var dados: Dictionary = VACINAS_DB[vacina_selecionada_idx]
	var desbloqueada := vacinas_desbloqueadas.has(dados["id"])
	vertical_scroll.scroll_vertical = 0
	
	if desbloqueada:
		var paginas: Array = dados["paginas"]
		var pag_atual: Dictionary = paginas[pagina_atual_idx]
		
		color_badge.color = dados["cor"]
		vaccine_name_label.text = dados["nome"]
		target_disease_label.text = "Alvo: " + dados["doenca_alvo"] + " (" + dados["ala"] + ")"
		
		immunized_stamp.text = "✓ IMUNIZADO"
		immunized_stamp.add_theme_color_override("font_color", Color("#008947"))
		
		section_title_label.text = pag_atual["titulo"]
		content_text.text = pag_atual["texto"]
		
		prev_button.disabled = (pagina_atual_idx == 0)
		next_button.disabled = (pagina_atual_idx == paginas.size() - 1)
		
		var bolinhas: Array[String] = []
		for i in range(paginas.size()):
			bolinhas.append("●" if i == pagina_atual_idx else "○")
		dots_label.text = "   ".join(bolinhas)
	else:
		color_badge.color = Color("#37474F")
		vaccine_name_label.text = "??? — BLOQUEADA"
		target_disease_label.text = "Conclua a " + dados["ala"] + " para liberar"
		
		immunized_stamp.text = "🔒 PENDENTE"
		immunized_stamp.add_theme_color_override("font_color", Color("#E53935"))
		
		section_title_label.text = "ACESSO CLÍNICO RESTRITO"
		dots_label.text = "🔒   🔒   🔒   🔒"
		prev_button.disabled = true
		next_button.disabled = true
		
		content_text.text = "\n[center][b][color=#546E7A]REGISTRO BLOQUEADO[/color][/b]\nConclua a [b]%s[/b] para liberar esta ficha clínica.[/center]" % dados["ala"]

func _on_prev_page() -> void:
	if pagina_atual_idx > 0:
		pagina_atual_idx -= 1
		_atualizar_pagina()

func _on_next_page() -> void:
	if pagina_atual_idx < 3:
		pagina_atual_idx += 1
		_atualizar_pagina()

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
