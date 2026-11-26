extends Control

# --- CONSTANTES ---
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Cor fixa para o texto de todas as abas (não muda ao clicar ou passar o mouse)
const TAB_FONT_COLOR := Color("#1C262E")

# Banco de dados de conteúdo educacional e metadados de cada ala
const BRIEFING_DB := {
	"bcg": {
		"phase_number": "FASE 01",
		"sector": "RECEPÇÃO",
		"name": "Vacina: Tuberculose",
		"short_pathogen": "Mycobacterium tuberculosis",
		"color": Color("#EC407A"), # Rosa
		"phase_scene": "res://phases/phase_1.tscn",
		"components": [
			{"name": "1x Cepa Atenuada (M. bovis)", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_rosa.png"},
			{"name": "1x Seringa Estéril", "icon": "res://sprites/vaccinecomponent/syringe/syringe1.png"}
		],
		"tabs": [
			{
				"label": "Sobre",
				"title": "SOBRE A VACINA BCG",
				"text": "Criada em 1921, a BCG é uma vacina viva atenuada, produzida a partir de uma cepa enfraquecida de [i]Mycobacterium bovis[/i]. Seu principal objetivo é proteger crianças contra as formas mais graves da tuberculose, como a meningite tuberculosa e a tuberculose miliar."
			},
			{
				"label": "Patógeno",
				"title": "PATÓGENO ALVO",
				"text": "Bactéria [i]Mycobacterium tuberculosis[/i], também conhecida como bacilo de Koch. Afeta principalmente os pulmões, mas também pode atingir outros órgãos do corpo."
			},
			{
				"label": "Doença",
				"title": "SOBRE A TUBERCULOSE",
				"text": "A tuberculose é uma doença infecciosa transmitida pelo ar, principalmente pela inalação de partículas eliminadas por pessoas com tuberculose ativa ao tossir, falar ou espirrar. Pode causar tosse persistente, febre, suor noturno, cansaço e perda de peso. Em casos graves, pode provocar danos pulmonares e levar à morte."
			},
			{
				"label": "Fato vs. Fake",
				"title": "COMBATE À DESINFORMAÇÃO",
				"text": "[color=#E53935][b]Fake News:[/b][/color] A cicatriz da BCG é sinal de inflamação perigosa, contaminação ou erro na aplicação.\n\n[color=#008947][b]Verdade Científica:[/b][/color] A formação de uma pequena lesão seguida de cicatriz é uma reação esperada da BCG. A ausência de cicatriz, por si só, não significa que a vacina não tenha funcionado, e a revacinação apenas por falta de cicatriz não é recomendada pelo Ministério da Saúde."
			}
		]
	},
	"febre_amarela": {
		"phase_number": "FASE 02",
		"sector": "PEDIATRIA",
		"name": "Vacina: Febre Amarela",
		"short_pathogen": "Vírus Amarílico (Arbovírus)",
		"color": Color("#FFCA28"), # Amarelo
		"phase_scene": "res://phases/phase_2.tscn",
		"components": [
			{"name": "1x Cepa Viral Atenuada 17DD", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_dourada.png"},
			{"name": "1x Seringa Estéril", "icon": "res://sprites/vaccinecomponent/syringe/syringe1.png"}
		],
		"tabs": [
			{
				"label": "Sobre",
				"title": "SOBRE A VACINA CONTRA FEBRE AMARELA",
				"text": "Desenvolvida a partir da cepa 17D, obtida por Max Theiler e Henry Smith na década de 1930, a vacina contra a febre amarela é feita com vírus vivo atenuado. No Brasil, a Fiocruz produz a vacina utilizando a cepa 17DD. Uma única dose garante proteção para a vida toda."
			},
			{
				"label": "Patógeno",
				"title": "PATÓGENO ALVO",
				"text": "Vírus da Febre Amarela (um arbovírus). Após entrar no organismo pela picada do mosquito vetor, o vírus pode se disseminar e atingir principalmente o fígado, entre outros tecidos."
			},
			{
				"label": "Doença",
				"title": "SOBRE A FEBRE AMARELA",
				"text": "A febre amarela é uma doença infecciosa transmitida pela picada de mosquitos infectados. Os sintomas iniciais incluem febre súbita, dor de cabeça, dores no corpo, náuseas e fraqueza. Em uma parcela dos casos, a doença pode evoluir para uma forma grave, com icterícia (pele e olhos amarelados), hemorragias e risco de morte."
			},
			{
				"label": "Fato vs. Fake",
				"title": "COMBATE À DESINFORMAÇÃO",
				"text": "[color=#E53935][b]Fake News:[/b][/color] Matar macacos nas matas ajuda a impedir a propagação da febre amarela.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Macacos não transmitem a febre amarela diretamente para seres humanos. Eles também são vítimas da doença e funcionam como sentinelas, ajudando as autoridades a identificar regiões onde o vírus está circulando."
			}
		]
	},
	"hepatite_b": {
		"phase_number": "FASE 03",
		"sector": "BLOCO OPERATÓRIO",
		"name": "Vacina: Hepatite B",
		"short_pathogen": "Vírus da Hepatite B (HBV)",
		"color": Color("#E53935"), # Vermelho
		"phase_scene": "res://phases/phase_3.tscn",
		"components": [
			{"name": "2x Antígeno Recombinante HBsAg", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_vermelha.png"},
			{"name": "1x Seringa Estéril", "icon": "res://sprites/vaccinecomponent/syringe/syringe1.png"}
		],
		"tabs": [
			{
				"label": "Sobre",
				"title": "SOBRE A VACINA CONTRA HEPATITE B",
				"text": "A vacina contra a hepatite B utiliza o antígeno de superfície do vírus (HBsAg), produzido por tecnologia de DNA recombinante. Essa tecnologia permitiu fabricar uma vacina altamente segura sem utilizar o vírus completo."
			},
			{
				"label": "Patógeno",
				"title": "PATÓGENO ALVO",
				"text": "Vírus da Hepatite B (HBV). É silencioso, altamente contagioso e resistente no ambiente."
			},
			{
				"label": "Doença",
				"title": "SOBRE A HEPATITE B",
				"text": "A hepatite B pode ser transmitida pelo contato com sangue ou outros fluidos corporais infectados, inclusive por relações sexuais e exposição a instrumentos perfurocortantes contaminados. Quando se torna crônica, pode causar cirrose, insuficiência hepática e câncer de fígado."
			},
			{
				"label": "Fato vs. Fake",
				"title": "COMBATE À DESINFORMAÇÃO",
				"text": "[color=#E53935][b]Fake News:[/b][/color] Jovens saudáveis não precisam se preocupar com hepatite B, pois a doença atinge apenas grupos de risco.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Qualquer pessoa não vacinada pode ser infectada ao colocar um piercing, fazer tatuagem, usar alicates de unha não esterilizados ou ter relações sexuais. A vacinação em três doses é a barreira segura."
			}
		]
	},
	"triplice_viral": {
		"phase_number": "FASE 04",
		"sector": "LABORATÓRIO",
		"name": "Vacina: Tríplice Viral",
		"short_pathogen": "Vírus do Sarampo, Caxumba e Rubéola",
		"color": Color("#2196F3"), # Azul
		"phase_scene": "res://phases/phase_4.tscn",
		"components": [
			{"name": "1x Antígeno Viral Sarampo", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_azul.png"},
			{"name": "1x Antígeno Viral Caxumba + Rubéola", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_azul.png"},
			{"name": "1x Seringa Estéril", "icon": "res://sprites/vaccinecomponent/syringe/syringe1.png"}
		],
		"tabs": [
			{
				"label": "Sobre",
				"title": "SOBRE A VACINA TRÍPLICE VIRAL",
				"text": "Desenvolvida na década de 1960, é uma vacina combinada que protege contra três doenças ao mesmo tempo usando vírus enfraquecidos. É uma das maiores responsáveis pela queda da mortalidade infantil global."
			},
			{
				"label": "Patógeno",
				"title": "PATÓGENOS ALVO",
				"text": "Três vírus distintos: o vírus do Sarampo que ataca o sistema respiratório e nervoso; o vírus da Caxumba que ataca glândulas salivares; e o vírus da Rubéola que pode atravessar a placenta na gravidez."
			},
			{
				"label": "Doença",
				"title": "SOBRE SARAMPO, CAXUMBA E RUBÉOLA",
				"text": "Doenças altamente contagiosas transmitidas pelo ar. O Sarampo pode causar pneumonia grave e lesões cerebrais; a Caxumba incha o rosto e pode causar surdez e meningite; a Rubéola em grávidas pode gerar malformações severas nos bebês."
			},
			{
				"label": "Fato vs. Fake",
				"title": "COMBATE À DESINFORMAÇÃO",
				"text": "[color=#E53935][b]Fake News:[/b][/color] A vacina Tríplice Viral tem toxinas que causam Autismo nas crianças.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Não existe relação causal entre a vacinação e o autismo. A alegação surgiu de um estudo falho de 1998 que foi retratado e desmentido por dezenas de pesquisas científicas posteriores."
			}
		]
	},
	"covid19": {
		"phase_number": "FASE 05",
		"sector": "UTI CENTRAL",
		"name": "Vacina: COVID-19",
		"short_pathogen": "Coronavírus SARS-CoV-2",
		"color": Color("#43A047"), # Verde
		"phase_scene": "res://phases/phase_5.tscn",
		"components": [
			{"name": "2x Sequência RNA Mensageiro (mRNA)", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_verde.png"},
			{"name": "1x Nanopartícula Lipídica Protetora", "icon": "res://sprites/vaccinecomponent/ampoules/ampola_verde.png"},
			{"name": "1x Seringa Estéril", "icon": "res://sprites/vaccinecomponent/syringe/syringe1.png"}
		],
		"tabs": [
			{
				"label": "Sobre",
				"title": "SOBRE A VACINA CONTRA COVID-19",
				"text": "Fruto de décadas de estudos prévios, usa tecnologia avançada (como o RNA mensageiro). Ela entrega apenas as \"instruções\" para as nossas células criarem defesa contra a proteína Spike, sem precisar introduzir o vírus real no corpo."
			},
			{
				"label": "Patógeno",
				"title": "PATÓGENO ALVO",
				"text": "Vírus SARS-CoV-2. Usa a proteína \"Spike\" (como uma chave) para invadir e multiplicar-se rapidamente nas células dos pulmões e vasos sanguíneos."
			},
			{
				"label": "Doença",
				"title": "SOBRE A COVID-19",
				"text": "A COVID-19 é uma síndrome respiratória severa transmitida pelo ar que pode variar de casos leves até quadros graves com falta de ar, queda de oxigenação, tromboses, insuficiência respiratória e alterações em vários órgãos."
			},
			{
				"label": "Fato vs. Fake",
				"title": "COMBATE À DESINFORMAÇÃO",
				"text": "[color=#E53935][b]Fake News:[/b][/color] As vacinas de RNA mensageiro alteram o DNA humano ou possuem microchips.\n\n[color=#008947][b]Verdade Científica:[/b][/color] O RNA mensageiro não entra no núcleo da célula onde está o DNA e não altera os genes. Além disso, vacinas não contêm componentes eletrônicos; o mRNA é degradado naturalmente após ensinar o sistema imune."
			}
		]
	}
}

# --- REFERÊNCIAS AOS NÓS ---
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var back_button: Button = %BackButton
@onready var subtitle_label: Label = %SubtitleLabel

@onready var color_badge: ColorRect = %ColorBadge
@onready var sector_tag_label: Label = %SectorTagLabel
@onready var vaccine_name_label: Label = %VaccineNameLabel
@onready var pathogen_name_label: Label = %PathogenNameLabel
@onready var components_list_vbox: VBoxContainer = %ComponentsListVBox
@onready var enter_wing_button: Button = %EnterWingButton

@onready var tabs_hbox: HBoxContainer = %TabsHBox
@onready var active_tab_title_label: Label = %ActiveTabTitleLabel
@onready var read_progress_label: Label = %ReadProgressLabel
@onready var vertical_scroll: ScrollContainer = %VerticalScroll
@onready var content_text: RichTextLabel = %ContentText

# --- VARIÁVEIS DE ESTADO ---
var current_wing_id: String = "bcg"
var wing_data: Dictionary = {}
var active_tab_index: int = 0
var read_tabs: Array[bool] = []
var tab_buttons: Array[Button] = []
var _can_accept_keyboard: bool = false


func _ready() -> void:
	get_tree().paused = false

	back_button.pressed.connect(_on_back_pressed)
	enter_wing_button.pressed.connect(_on_enter_wing_pressed)

	_load_selected_wing()
	_populate_side_summary()
	_build_required_tabs()
	_select_tab(0)

	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)

	# Trava de 0.15s para ignorar o Enter residual vindo da tela de Seleção de Fases
	await get_tree().create_timer(0.15, true).timeout
	_can_accept_keyboard = true


# Permite navegar entre abas, avançar leitura obrigatória e entrar na ala por teclado ou controle
func _input(event: InputEvent) -> void:
	if not _can_accept_keyboard or tab_buttons.is_empty():
		return

	var viewport := get_viewport()

	# ESC ou Bola retorna imediatamente para o Mapa de Infiltração
	if event.is_action_pressed("ui_cancel"):
		viewport.set_input_as_handled()
		AudioManager.play_sfx("ui_click")
		_on_back_pressed()
		return

	# Enter, Espaço ou X avança para a próxima aba não lida e, ao concluir todas, entra na ala
	if event.is_action_pressed("ui_accept"):
		if viewport.gui_get_focus_owner() == back_button:
			return

		viewport.set_input_as_handled()

		var next_unread_index := -1
		for offset in range(1, tab_buttons.size()):
			var tab_index := (active_tab_index + offset) % tab_buttons.size()
			if not read_tabs[tab_index]:
				next_unread_index = tab_index
				break

		if next_unread_index != -1:
			AudioManager.play_sfx("ui_hover")
			_select_tab(next_unread_index)
		elif not enter_wing_button.disabled:
			AudioManager.play_sfx("ui_click")
			_on_enter_wing_pressed()
		return

	# Setas, D-Pad, Analógico ou L1/R1 alternam livremente entre as abas
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_tab_next"):
		viewport.set_input_as_handled()
		AudioManager.play_sfx("ui_hover")
		_select_tab((active_tab_index + 1) % tab_buttons.size())
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_tab_prev"):
		viewport.set_input_as_handled()
		AudioManager.play_sfx("ui_hover")
		_select_tab((active_tab_index - 1 + tab_buttons.size()) % tab_buttons.size())


# Reposiciona e ajusta a largura da área de emissão das partículas de fundo
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# Carrega o identificador da ala escolhida na sessão e busca seu conteúdo no banco
func _load_selected_wing() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		current_wing_id = config.get_value("sessao", "ala_selecionada", "bcg")
	if not BRIEFING_DB.has(current_wing_id):
		current_wing_id = "bcg"
	wing_data = BRIEFING_DB[current_wing_id]


# Preenche o painel lateral esquerdo com dados da vacina e lista de componentes da fase
func _populate_side_summary() -> void:
	color_badge.color = wing_data["color"]
	sector_tag_label.text = "%s • %s" % [wing_data["phase_number"], wing_data["sector"]]
	vaccine_name_label.text = wing_data["name"]
	pathogen_name_label.text = wing_data["short_pathogen"]
	subtitle_label.text = "%s — %s // LEITURA OBRIGATÓRIA DO PROTOCOLO" % [wing_data["phase_number"], wing_data["sector"]]

	for child in components_list_vbox.get_children():
		child.queue_free()

	for comp in wing_data["components"]:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var slot_frame := PanelContainer.new()
		slot_frame.custom_minimum_size = Vector2(38, 38)
		slot_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var slot_style := StyleBoxFlat.new()
		slot_style.bg_color = Color(1, 1, 1, 1)
		slot_style.border_width_left = 2
		slot_style.border_width_top = 2
		slot_style.border_width_right = 2
		slot_style.border_width_bottom = 2
		slot_style.border_color = wing_data["color"]
		slot_style.set_corner_radius_all(6)
		slot_style.content_margin_left = 3
		slot_style.content_margin_top = 3
		slot_style.content_margin_right = 3
		slot_style.content_margin_bottom = 3
		slot_frame.add_theme_stylebox_override("panel", slot_style)

		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_path: String = comp["icon"]
		if ResourceLoader.exists(icon_path):
			tex_rect.texture = load(icon_path)
		else:
			var placeholder := ColorRect.new()
			placeholder.color = Color(wing_data["color"].r, wing_data["color"].g, wing_data["color"].b, 0.25)
			tex_rect.add_child(placeholder)
			placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		slot_frame.add_child(tex_rect)

		var comp_label := Label.new()
		comp_label.text = comp["name"]
		comp_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		comp_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		comp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		comp_label.add_theme_font_size_override("font_size", 14)
		comp_label.add_theme_color_override("font_color", Color("#1C262E"))

		row.add_child(slot_frame)
		row.add_child(comp_label)
		components_list_vbox.add_child(row)


# Cria os botões das abas obrigatórias de leitura do protocolo e inicializa o controle de leitura
func _build_required_tabs() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	tab_buttons.clear()

	var tabs: Array = wing_data["tabs"]
	read_tabs.clear()
	read_tabs.resize(tabs.size())
	read_tabs.fill(false)

	for i in range(tabs.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		# Impede que o foco global roube o estilo da aba ou pule direto para a última aba
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = tabs[i]["label"].to_upper()
		btn.add_theme_font_size_override("font_size", 15)

		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)

		btn.pressed.connect(_select_tab.bind(i))
		tabs_hbox.add_child(btn)
		tab_buttons.append(btn)


# Seleciona uma aba, marca-a como lida e atualiza o texto exibido
func _select_tab(index: int) -> void:
	active_tab_index = index
	read_tabs[index] = true
	vertical_scroll.scroll_vertical = 0

	var tabs: Array = wing_data["tabs"]
	var current_tab: Dictionary = tabs[index]

	active_tab_title_label.text = current_tab["title"]
	content_text.text = "[fill]" + current_tab["text"] + "[/fill]"

	_update_tabs_and_unlock_state()


# Atualiza o estado visual das abas e libera o botão de entrada na ala após ler todas
func _update_tabs_and_unlock_state() -> void:
	var tabs: Array = wing_data["tabs"]
	var read_count := 0

	for i in range(tab_buttons.size()):
		var btn := tab_buttons[i]
		var is_read := read_tabs[i]
		if is_read:
			read_count += 1

		var prefix := "✓ " if is_read else "○ "
		btn.text = prefix + tabs[i]["label"].to_upper()

		var tab_style := StyleBoxFlat.new()
		tab_style.set_corner_radius_all(8)
		tab_style.border_width_left = 2
		tab_style.border_width_top = 2
		tab_style.border_width_right = 2
		tab_style.border_width_bottom = 4

		if i == active_tab_index:
			tab_style.bg_color = Color("#BBDEFB")
			tab_style.border_color = Color("#1976D2")
		elif is_read:
			tab_style.bg_color = Color("#E8F5E9")
			tab_style.border_color = Color("#00C853")
		else:
			tab_style.bg_color = Color("#ECEFF1")
			tab_style.border_color = Color("#90A4AE")

		var hover_style := tab_style.duplicate()
		if i != active_tab_index:
			hover_style.bg_color = Color("#E3F2FD")

		btn.add_theme_stylebox_override("normal", tab_style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("focus", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)

	read_progress_label.text = "LEITURA OBRIGATÓRIA: %d / %d" % [read_count, tab_buttons.size()]

	if read_count == tab_buttons.size():
		enter_wing_button.disabled = false
		enter_wing_button.text = "ENTRAR NA ALA  ▶"
		read_progress_label.add_theme_color_override("font_color", Color("#008947"))
	else:
		enter_wing_button.disabled = true
		enter_wing_button.text = "🔒 LEIA AS 4 ABAS (%d/%d)" % [read_count, tab_buttons.size()]
		read_progress_label.add_theme_color_override("font_color", Color("#546E7A"))


# --- CALLBACKS DOS BOTÕES ---
# Carrega a cena jogável da ala atual após a conclusão da leitura obrigatória
func _on_enter_wing_pressed() -> void:
	var target_scene: String = wing_data["phase_scene"]
	if ResourceLoader.exists(target_scene):
		get_tree().change_scene_to_file(target_scene)
	else:
		push_warning("Cena da fase ainda não criada: " + target_scene)


# Retorna ao Mapa de Infiltração (Seleção de Alas)
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)
