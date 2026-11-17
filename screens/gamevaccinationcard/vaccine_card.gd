extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const VACINAS_DB := [
	{
		"id": "bcg",
		"nome": "Vacina: Tuberculose",
		"ala": "Ala 01",
		"cor": Color("#EC407A"), # Rosa
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "Criada em 1921, a BCG é uma vacina viva atenuada, produzida a partir de uma cepa enfraquecida de [i]Mycobacterium bovis[/i]. Seu principal objetivo é proteger crianças contra as formas mais graves da tuberculose, como a meningite tuberculosa e a tuberculose miliar."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "Bactéria [i]Mycobacterium tuberculosis[/i], também conhecido como bacilo de Koch. Afeta principalmente os pulmões, mas também pode atingir outros órgãos do corpo."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "A tuberculose é uma doença infecciosa transmitida pelo ar, principalmente pela inalação de partículas eliminadas por pessoas com tuberculose ativa ao tossir, falar ou espirrar. Pode causar tosse persistente, febre, suor noturno, cansaço e perda de peso. Em casos graves, pode provocar danos pulmonares e levar à morte."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] A cicatriz da BCG é sinal de inflamação perigosa, contaminação ou erro na aplicação.\n\n[color=#008947][b]Verdade Científica:[/b][/color] A formação de uma pequena lesão seguida de cicatriz é uma reação esperada da BCG. A ausência de cicatriz, por si só, não significa que a vacina não tenha funcionado, e a revacinação apenas por falta de cicatriz não é recomendada pelo Ministério da Saúde."
			}
		]
	},
	{
		"id": "febre_amarela",
		"nome": "Vacina: Febre Amarela",
		"ala": "Ala 02",
		"cor": Color("#FFCA28"), # Amarelo
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "Desenvolvida a partir da cepa 17D, obtida por Max Theiler e Henry Smith na década de 1930, a vacina contra a febre amarela é feita com vírus vivo atenuado. No Brasil, a Fiocruz produz a vacina utilizando a cepa 17DD. A imunização é uma das principais formas de prevenção da doença, onde uma única dose garante proteção para a vida toda."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "Vírus da Febre Amarela (um arbovírus). Após entrar no organismo, o vírus pode se disseminar e atingir principalmente o fígado, entre outros tecidos."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "A febre amarela é uma doença infecciosa transmitida pela picada de mosquitos infectados. Os sintomas iniciais incluem febre súbita, dor de cabeça, dores no corpo, náuseas e fraqueza. Em uma parcela dos casos, a doença pode evoluir para uma forma grave, com icterícia (pele e olhos amarelados), hemorragias, alterações de órgãos e risco de morte."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] Matar macacos nas matas ajuda a impedir a propagação da febre amarela.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Macacos não transmitem a febre amarela diretamente para seres humanos. Eles também são vítimas da doença e funcionam como sentinelas, ajudando as autoridades a identificar regiões onde o vírus está circulando."
			}
		]
	},
	{
		"id": "hepatite_b",
		"nome": "Vacina: Hepatite B",
		"ala": "Ala 03",
		"cor": Color("#E53935"), # Vermelho
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "A vacina contra a hepatite B utiliza principalmente o antígeno de superfície do vírus (HBsAg), produzido por tecnologia de DNA recombinante. Essa tecnologia permitiu produzir a vacina sem utilizar o vírus completo. Vacinas recombinantes contra a hepatite B começaram a ser desenvolvidas na década de 1980."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "Vírus da Hepatite B (HBV). É silencioso, altamente contagioso e resistente."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "A hepatite B pode ser transmitida pelo contato com sangue ou outros fluidos corporais infectados, inclusive por relações sexuais e pela exposição a instrumentos perfurocortantes contaminados. Muitas vezes a infecção não apresenta sintomas no início. Quando se torna crônica, pode causar cirrose, insuficiência hepática e câncer de fígado."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] Jovens saudáveis não precisam se preocupar com hepatite B, pois a doença atinge apenas grupos de risco.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Qualquer pessoa não vacinada pode ser infectada. Pessoas não imunizadas ficam expostas ao colocar um piercing, fazer tatuagem, usar alicates de unha não esterilizados ou ter relações sexuais. A vacinação em três doses é a única barreira segura."
			}
		]
	},
	{
		"id": "triplice_viral",
		"nome": "Vacina: Tríplice Viral",
		"ala": "Ala 04",
		"cor": Color("#2196F3"), # Azul
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "Desenvolvida na década de 1960, é uma vacina combinada que protege contra três doenças ao mesmo tempo usando vírus enfraquecidos. É uma das maiores responsáveis pela queda da mortalidade infantil global."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "Três vírus distintos: o vírus do Sarampo (Paramyxoviridae) que ataca o sistema respiratório e nervoso; o vírus da Caxumba que ataca glândulas salivares; e o vírus da Rubéola (Matonaviridae) que pode atravessar a placenta na gravidez."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "Doenças altamente contagiosas transmitidas pelo ar. O Sarampo pode causar pneumonia grave e lesões cerebrais; a Caxumba incha o rosto e pode causar surdez e meningite; a Rubéola em grávidas pode gerar malformações severas nos bebês."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] A vacina Tríplice Viral tem toxinas que causam Autismo nas crianças.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Não existe relação causal entre a vacinação e o autismo. A alegação ganhou força após um estudo publicado em 1998, que posteriormente foi considerado seriamente falho e retirado pela revista que o publicou. Pesquisas realizadas desde então não encontraram essa associação."
			}
		]
	},
	{
		"id": "covid19",
		"nome": "Vacina: COVID-19",
		"ala": "Ala 05",
		"cor": Color("#43A047"), # Verde
		"paginas": [
			{
				"titulo": "1/4 — SOBRE A VACINA",
				"texto": "Fruto de décadas de estudos prévios, usa tecnologia avançada (como o RNA mensageiro). Ela entrega apenas as \"instruções\" para as nossas células criarem defesa, sem precisar introduzir o vírus real no corpo."
			},
			{
				"titulo": "2/4 — PATÓGENO",
				"texto": "Vírus SARS-CoV-2. Usa a proteína \"Spike\" (como uma chave) para invadir e multiplicar-se rapidamente nas células dos pulmões e vasos sanguíneos."
			},
			{
				"titulo": "3/4 — DOENÇA",
				"texto": "A COVID-19 é uma síndrome respiratória severa transmitida pelo ar que pode variar de casos sem sintomas ou leves até quadros graves e críticos. Os sintomas podem incluir febre, tosse, cansaço, dor de garganta, dor de cabeça e perda de olfato ou paladar. Nos casos graves, podem ocorrer falta de ar, queda da oxigenação, tromboses, insuficiência respiratória e alterações de vários órgãos."
			},
			{
				"titulo": "4/4 — FATO VS. FAKE",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] As vacinas de RNA mensageiro alteram o DNA humano ou possuem microchips para controlar as pessoas.\n\n[color=#008947][b]Verdade Científica:[/b][/color] O RNA mensageiro da vacina não entra no núcleo da célula, onde está o DNA, e não altera os genes. Além disso, as vacinas contra COVID-19 não contêm microchips ou componentes eletrônicos, sendo impossível um microchip passar pelo lúmen microscópico de uma agulha. O RNA é utilizado temporariamente pelas células e depois é degradado pelo organismo."
			}
		]
	}
]

@onready var vaccine_grid: VBoxContainer = %VaccineGrid
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var subtitle_label: Label = %SubtitleLabel

@onready var color_badge: ColorRect = %ColorBadge
@onready var vaccine_name_label: Label = %VaccineNameLabel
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
		var salvas = config.get_value("progresso", "desbloqueadas", ["bcg", "febre_amarela", "hepatite_b"])
		vacinas_desbloqueadas.assign(salvas)
	else:
		vacinas_desbloqueadas.assign(["bcg", "febre_amarela", "hepatite_b", "triplice_viral", "covid19"])
		_salvar_progresso()
		return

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
			btn.add_theme_stylebox_override("pressed", style_hov)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("focus", style_hov)
		else:
			btn.text = "  ?  BLOQUEADA (" + dados["ala"] + ")"
			btn.add_theme_color_override("font_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_hover_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_focus_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_pressed_color", Color("#CFD8DC"))
			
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
			btn.add_theme_stylebox_override("pressed", style_lock_hov)
			btn.add_theme_stylebox_override("hover", style_lock_hov)
			btn.add_theme_stylebox_override("focus", style_lock_hov)
		
		btn.pressed.connect(_selecionar_vacina.bind(i))
		btn.focus_entered.connect(_selecionar_vacina.bind(i))
		vaccine_grid.add_child(btn)
	
	# Amarra a navegação vertical entre o BackButton e as 5 vacinas da lista
	var back_btn: Button = %BackButton
	var total_btns := vaccine_grid.get_child_count()
	if total_btns > 0:
		var primeiro_btn := vaccine_grid.get_child(0) as Control
		back_btn.focus_neighbor_bottom = primeiro_btn.get_path()
		primeiro_btn.focus_neighbor_top = back_btn.get_path()
		
		for idx in range(total_btns):
			var atual := vaccine_grid.get_child(idx) as Control
			atual.focus_neighbor_left = atual.get_path()
			atual.focus_neighbor_right = atual.get_path()
			if idx > 0:
				atual.focus_neighbor_top = (vaccine_grid.get_child(idx - 1) as Control).get_path()
			if idx < total_btns - 1:
				atual.focus_neighbor_bottom = (vaccine_grid.get_child(idx + 1) as Control).get_path()
		
		primeiro_btn.grab_focus()
	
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
		
		immunized_stamp.text = "✓ IMUNIZADO"
		immunized_stamp.add_theme_color_override("font_color", Color("#008947"))
		
		section_title_label.text = pag_atual["titulo"]
		content_text.text = "[fill]" + pag_atual["texto"] + "[/fill]"
		
		prev_button.disabled = (pagina_atual_idx == 0)
		next_button.disabled = (pagina_atual_idx == paginas.size() - 1)
		
		var bolinhas: Array[String] = []
		for i in range(paginas.size()):
			bolinhas.append("●" if i == pagina_atual_idx else "○")
		dots_label.text = "   ".join(bolinhas)
	else:
		color_badge.color = Color("#37474F")
		vaccine_name_label.text = "??? — Registro Bloqueado"
		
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
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var dados: Dictionary = VACINAS_DB[vacina_selecionada_idx]
		var desbloqueada := vacinas_desbloqueadas.has(dados["id"])
		if not desbloqueada:
			return
		
		if event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_on_next_page()
		elif event.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			_on_prev_page()
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
