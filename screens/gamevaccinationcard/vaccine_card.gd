extends Control

# --- CONSTANTES ---
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Banco de dados das fichas clínicas exibidas na Caderneta de Vacinação
const VACCINES_DB := [
	{
		"id": "bcg",
		"name": "Vacina: Tuberculose",
		"wing": "Ala 01",
		"color": Color("#EC407A"), # Rosa
		"pages": [
			{
				"title": "1/4 — SOBRE A VACINA",
				"text": "Criada em 1921, a BCG é uma vacina viva atenuada, produzida a partir de uma cepa enfraquecida de [i]Mycobacterium bovis[/i]. Seu principal objetivo é proteger crianças contra as formas mais graves da tuberculose, como a meningite tuberculosa e a tuberculose miliar."
			},
			{
				"title": "2/4 — PATÓGENO",
				"text": "Bactéria [i]Mycobacterium tuberculosis[/i], também conhecido como bacilo de Koch. Afeta principalmente os pulmões, mas também pode atingir outros órgãos do corpo."
			},
			{
				"title": "3/4 — DOENÇA",
				"text": "A tuberculose é uma doença infecciosa transmitida pelo ar, principalmente pela inalação de partículas eliminadas por pessoas com tuberculose ativa ao tossir, falar ou espirrar. Pode causar tosse persistente, febre, suor noturno, cansaço e perda de peso. Em casos graves, pode provocar danos pulmonares e levar à morte."
			},
			{
				"title": "4/4 — FATO VS. FAKE",
				"text": "[color=#E53935][b]Fake News:[/b][/color] A cicatriz da BCG é sinal de inflamação perigosa, contaminação ou erro na aplicação.\n\n[color=#008947][b]Verdade Científica:[/b][/color] A formação de uma pequena lesão seguida de cicatriz é uma reação esperada da BCG. A ausência de cicatriz, por si só, não significa que a vacina não tenha funcionado, e a revacinação apenas por falta de cicatriz não é recomendada pelo Ministério da Saúde."
			}
		]
	},
	{
		"id": "febre_amarela",
		"name": "Vacina: Febre Amarela",
		"wing": "Ala 02",
		"color": Color("#FFCA28"), # Amarelo
		"pages": [
			{
				"title": "1/4 — SOBRE A VACINA",
				"text": "Desenvolvida a partir da cepa 17D, obtida por Max Theiler e Henry Smith na década de 1930, a vacina contra a febre amarela é feita com vírus vivo atenuado. No Brasil, a Fiocruz produz a vacina utilizando a cepa 17DD. A imunização é uma das principais formas de prevenção da doença, onde uma única dose garante proteção para a vida toda."
			},
			{
				"title": "2/4 — PATÓGENO",
				"text": "Vírus da Febre Amarela (um arbovírus). Após entrar no organismo, o vírus pode se disseminar e atingir principalmente o fígado, entre outros tecidos."
			},
			{
				"title": "3/4 — DOENÇA",
				"text": "A febre amarela é uma doença infecciosa transmitida pela picada de mosquitos infectados. Os sintomas iniciais incluem febre súbita, dor de cabeça, dores no corpo, náuseas e fraqueza. Em uma parcela dos casos, a doença pode evoluir para uma forma grave, com icterícia (pele e olhos amarelados), hemorragias, alterações de órgãos e risco de morte."
			},
			{
				"title": "4/4 — FATO VS. FAKE",
				"text": "[color=#E53935][b]Fake News:[/b][/color] Matar macacos nas matas ajuda a impedir a propagação da febre amarela.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Macacos não transmitem a febre amarela diretamente para seres humanos. Eles também são vítimas da doença e funcionam como sentinelas, ajudando as autoridades a identificar regiões onde o vírus está circulando."
			}
		]
	},
	{
		"id": "hepatite_b",
		"name": "Vacina: Hepatite B",
		"wing": "Ala 03",
		"color": Color("#E53935"), # Vermelho
		"pages": [
			{
				"title": "1/4 — SOBRE A VACINA",
				"text": "A vacina contra a hepatite B utiliza principalmente o antígeno de superfície do vírus (HBsAg), produzido por tecnologia de DNA recombinante. Essa tecnologia permitiu produzir a vacina sem utilizar o vírus completo. Vacinas recombinantes contra a hepatite B começaram a ser desenvolvidas na década de 1980."
			},
			{
				"title": "2/4 — PATÓGENO",
				"text": "Vírus da Hepatite B (HBV). É silencioso, altamente contagioso e resistente."
			},
			{
				"title": "3/4 — DOENÇA",
				"text": "A hepatite B pode ser transmitida pelo contato com sangue ou outros fluidos corporais infectados, inclusive por relações sexuais e pela exposição a instrumentos perfurocortantes contaminados. Muitas vezes a infecção não apresenta sintomas no início. Quando se torna crônica, pode causar cirrose, insuficiência hepática e câncer de fígado."
			},
			{
				"title": "4/4 — FATO VS. FAKE",
				"text": "[color=#E53935][b]Fake News:[/b][/color] Jovens saudáveis não precisam se preocupar com hepatite B, pois a doença atinge apenas grupos de risco.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Qualquer pessoa não vacinada pode ser infectada. Pessoas não imunizadas ficam expostas ao colocar um piercing, fazer tatuagem, usar alicates de unha não esterilizados ou ter relações sexuais. A vacinação em três doses é a única barreira segura."
			}
		]
	},
	{
		"id": "triplice_viral",
		"name": "Vacina: Tríplice Viral",
		"wing": "Ala 04",
		"color": Color("#2196F3"), # Azul
		"pages": [
			{
				"title": "1/4 — SOBRE A VACINA",
				"text": "Desenvolvida na década de 1960, é uma vacina combinada que protege contra três doenças ao mesmo tempo usando vírus enfraquecidos. É uma das maiores responsáveis pela queda da mortalidade infantil global."
			},
			{
				"title": "2/4 — PATÓGENO",
				"text": "Três vírus distintos: o vírus do Sarampo (Paramyxoviridae) que ataca o sistema respiratório e nervoso; o vírus da Caxumba que ataca glândulas salivares; e o vírus da Rubéola (Matonaviridae) que pode atravessar a placenta na gravidez."
			},
			{
				"title": "3/4 — DOENÇA",
				"text": "Doenças altamente contagiosas transmitidas pelo ar. O Sarampo pode causar pneumonia grave e lesões cerebrais; a Caxumba incha o rosto e pode causar surdez e meningite; a Rubéola em grávidas pode gerar malformações severas nos bebês."
			},
			{
				"title": "4/4 — FATO VS. FAKE",
				"text": "[color=#E53935][b]Fake News:[/b][/color] A vacina Tríplice Viral tem toxinas que causam Autismo nas crianças.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Não existe relação causal entre a vacinação e o autismo. A alegação ganhou força após um estudo publicado em 1998, que posteriormente foi considerado seriamente falho e retirado pela revista que o publicou. Pesquisas realizadas desde então não encontraram essa associação."
			}
		]
	},
	{
		"id": "covid19",
		"name": "Vacina: COVID-19",
		"wing": "Ala 05",
		"color": Color("#43A047"), # Verde
		"pages": [
			{
				"title": "1/4 — SOBRE A VACINA",
				"text": "Fruto de décadas de estudos prévios, usa tecnologia avançada (como o RNA mensageiro). Ela entrega apenas as \"instruções\" para as nossas células criarem defesa, sem precisar introduzir o vírus real no corpo."
			},
			{
				"title": "2/4 — PATÓGENO",
				"text": "Vírus SARS-CoV-2. Usa a proteína \"Spike\" (como uma chave) para invadir e multiplicar-se rapidamente nas células dos pulmões e vasos sanguíneos."
			},
			{
				"title": "3/4 — DOENÇA",
				"text": "A COVID-19 é uma síndrome respiratória severa transmitida pelo ar que pode variar de casos sem sintomas ou leves até quadros graves e críticos. Os sintomas podem incluir febre, tosse, cansaço, dor de garganta, dor de cabeça e perda de olfato ou paladar. Nos casos graves, podem ocorrer falta de ar, queda da oxigenação, tromboses, insuficiência respiratória e alterações de vários órgãos."
			},
			{
				"title": "4/4 — FATO VS. FAKE",
				"text": "[color=#E53935][b]Fake News:[/b][/color] As vacinas de RNA mensageiro alteram o DNA humano ou possuem microchips para controlar as pessoas.\n\n[color=#008947][b]Verdade Científica:[/b][/color] O RNA mensageiro da vacina não entra no núcleo da célula, onde está o DNA, e não altera os genes. Além disso, as vacinas contra COVID-19 não contêm microchips ou componentes eletrônicos, sendo impossível um microchip passar pelo lúmen microscópico de uma agulha. O RNA é utilizado temporariamente pelas células e depois é degradado pelo organismo."
			}
		]
	}
]

# --- REFERÊNCIAS AOS NÓS ---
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

# --- VARIÁVEIS DE ESTADO ---
var unlocked_vaccines: Array[String] = []
var selected_vaccine_index: int = -1
var current_page_index: int = 0


func _ready() -> void:
	get_tree().paused = false

	%BackButton.pressed.connect(_on_back_pressed)
	prev_button.pressed.connect(_on_prev_page)
	next_button.pressed.connect(_on_next_page)

	_load_progress()
	_build_vaccine_grid()
	_select_vaccine(0)

	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)


# Permite alternar entre as páginas da ficha clínica com direcionais horizontais ou L1/R1
func _input(event: InputEvent) -> void:
	var is_next := event.is_action_pressed("ui_right") or event.is_action_pressed("ui_tab_next")
	var is_prev := event.is_action_pressed("ui_left") or event.is_action_pressed("ui_tab_prev")
	if not is_next and not is_prev:
		return

	if selected_vaccine_index < 0:
		return

	var vaccine_data: Dictionary = VACCINES_DB[selected_vaccine_index]
	if not unlocked_vaccines.has(vaccine_data["id"]):
		return

	var last_page_index: int = (vaccine_data["pages"] as Array).size() - 1
	get_viewport().set_input_as_handled()

	if is_next and current_page_index < last_page_index:
		AudioManager.play_sfx("ui_hover")
		_on_next_page()
	elif is_prev and current_page_index > 0:
		AudioManager.play_sfx("ui_hover")
		_on_prev_page()


# Reposiciona e ajusta a largura da área de emissão das partículas de fundo
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# Carrega as vacinas desbloqueadas do arquivo de save
func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		var saved_list = config.get_value("progresso", "desbloqueadas", ["bcg", "febre_amarela", "hepatite_b"])
		unlocked_vaccines.assign(saved_list)
	else:
		unlocked_vaccines.assign(["bcg", "febre_amarela", "hepatite_b", "triplice_viral", "covid19"])
		_save_progress()


func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("progresso", "desbloqueadas", unlocked_vaccines)
	config.save(SAVE_PATH)


# Monta os botões da lista lateral de vacinas e configura a navegação vertical por teclado
func _build_vaccine_grid() -> void:
	for child in vaccine_grid.get_children():
		child.queue_free()

	var unlocked_count := 0

	for i in range(VACCINES_DB.size()):
		var vaccine_data: Dictionary = VACCINES_DB[i]
		var is_unlocked := unlocked_vaccines.has(vaccine_data["id"])
		if is_unlocked:
			unlocked_count += 1

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 62)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.add_theme_font_size_override("font_size", 18)

		if is_unlocked:
			btn.text = "  ✓  " + vaccine_data["name"]
			btn.add_theme_color_override("font_color", Color("#222222"))
			btn.add_theme_color_override("font_hover_color", Color("#222222"))
			btn.add_theme_color_override("font_focus_color", Color("#222222"))
			btn.add_theme_color_override("font_pressed_color", Color("#222222"))

			var normal_style := StyleBoxFlat.new()
			normal_style.bg_color = Color(1, 1, 1, 0.98)
			normal_style.border_width_left = 8
			normal_style.border_width_top = 2
			normal_style.border_width_right = 2
			normal_style.border_width_bottom = 3
			normal_style.border_color = vaccine_data["color"]
			normal_style.set_corner_radius_all(6)
			normal_style.content_margin_left = 10

			var hover_style := normal_style.duplicate()
			hover_style.bg_color = Color("#00E676")

			btn.add_theme_stylebox_override("normal", normal_style)
			btn.add_theme_stylebox_override("pressed", hover_style)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_stylebox_override("focus", hover_style)
		else:
			btn.text = "  ?  BLOQUEADA (" + vaccine_data["wing"] + ")"
			btn.add_theme_color_override("font_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_hover_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_focus_color", Color("#CFD8DC"))
			btn.add_theme_color_override("font_pressed_color", Color("#CFD8DC"))

			var locked_style := StyleBoxFlat.new()
			locked_style.bg_color = Color("#263238")
			locked_style.border_width_left = 8
			locked_style.border_width_top = 2
			locked_style.border_width_right = 2
			locked_style.border_width_bottom = 3
			locked_style.border_color = Color("#546E7A")
			locked_style.set_corner_radius_all(6)
			locked_style.content_margin_left = 10

			var locked_hover_style := locked_style.duplicate()
			locked_hover_style.bg_color = Color("#37474F")

			btn.add_theme_stylebox_override("normal", locked_style)
			btn.add_theme_stylebox_override("pressed", locked_hover_style)
			btn.add_theme_stylebox_override("hover", locked_hover_style)
			btn.add_theme_stylebox_override("focus", locked_hover_style)

		btn.pressed.connect(_select_vaccine.bind(i))
		btn.focus_entered.connect(_select_vaccine.bind(i))
		vaccine_grid.add_child(btn)

	# Conecta a navegação vertical entre o botão Voltar e os itens da lista de vacinas
	var back_btn: Button = %BackButton
	var total_buttons := vaccine_grid.get_child_count()
	if total_buttons > 0:
		var first_button := vaccine_grid.get_child(0) as Control
		back_btn.focus_neighbor_bottom = first_button.get_path()
		first_button.focus_neighbor_top = back_btn.get_path()

		for idx in range(total_buttons):
			var current_button := vaccine_grid.get_child(idx) as Control
			current_button.focus_neighbor_left = current_button.get_path()
			current_button.focus_neighbor_right = current_button.get_path()
			if idx > 0:
				current_button.focus_neighbor_top = (vaccine_grid.get_child(idx - 1) as Control).get_path()
			if idx < total_buttons - 1:
				current_button.focus_neighbor_bottom = (vaccine_grid.get_child(idx + 1) as Control).get_path()

		first_button.grab_focus()

	subtitle_label.text = "IMUNIZAÇÃO: %d / %d DESBLOQUEADAS" % [unlocked_count, VACCINES_DB.size()]


# Seleciona uma vacina na lista e reinicia a leitura na primeira página
func _select_vaccine(index: int) -> void:
	if index == selected_vaccine_index:
		return
	selected_vaccine_index = index
	current_page_index = 0
	_update_page()


# Atualiza o painel direito com a página ativa da vacina ou o aviso de registro bloqueado
func _update_page() -> void:
	var vaccine_data: Dictionary = VACCINES_DB[selected_vaccine_index]
	var is_unlocked := unlocked_vaccines.has(vaccine_data["id"])
	vertical_scroll.scroll_vertical = 0

	if is_unlocked:
		var pages: Array = vaccine_data["pages"]
		var current_page: Dictionary = pages[current_page_index]

		color_badge.color = vaccine_data["color"]
		vaccine_name_label.text = vaccine_data["name"]

		immunized_stamp.text = "✓ IMUNIZADO"
		immunized_stamp.add_theme_color_override("font_color", Color("#008947"))

		section_title_label.text = current_page["title"]
		content_text.text = "[fill]" + current_page["text"] + "[/fill]"

		prev_button.disabled = (current_page_index == 0)
		next_button.disabled = (current_page_index == pages.size() - 1)

		# Devolve o foco para a vacina atual se a seta clicada acabou de ficar desabilitada
		var focused_control := get_viewport().gui_get_focus_owner()
		if (focused_control == next_button and next_button.disabled) or (focused_control == prev_button and prev_button.disabled):
			if selected_vaccine_index >= 0 and selected_vaccine_index < vaccine_grid.get_child_count():
				(vaccine_grid.get_child(selected_vaccine_index) as Control).grab_focus()

		var dots: Array[String] = []
		for i in range(pages.size()):
			dots.append("●" if i == current_page_index else "○")
		dots_label.text = "   ".join(dots)
	else:
		color_badge.color = Color("#37474F")
		vaccine_name_label.text = "??? — Registro Bloqueado"

		immunized_stamp.text = "🔒 PENDENTE"
		immunized_stamp.add_theme_color_override("font_color", Color("#E53935"))

		section_title_label.text = "ACESSO CLÍNICO RESTRITO"
		dots_label.text = "🔒   🔒   🔒   🔒"
		prev_button.disabled = true
		next_button.disabled = true

		content_text.text = "\n[center][b][color=#546E7A]REGISTRO BLOQUEADO[/color][/b]\nConclua a [b]%s[/b] para liberar esta ficha clínica.[/center]" % vaccine_data["wing"]


func _on_prev_page() -> void:
	if current_page_index > 0:
		current_page_index -= 1
		_update_page()


func _on_next_page() -> void:
	var pages: Array = VACCINES_DB[selected_vaccine_index]["pages"]
	if current_page_index < pages.size() - 1:
		current_page_index += 1
		_update_page()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
