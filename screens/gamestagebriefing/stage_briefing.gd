extends Control

const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Cor fixa para o texto de TODAS as abas (nunca muda ao clicar ou passar o mouse)
const TAB_FONT_COLOR := Color("#1C262E")

const BRIEFING_DB := {
	"bcg": {
		"fase_num": "FASE 01",
		"setor": "RECEPÇÃO",
		"nome": "Vacina: Tuberculose",
		"patogeno_curto": "Mycobacterium tuberculosis",
		"cor": Color("#EC407A"), # Rosa
		"cena_fase": "res://phase/phase_1.tscn",
		"componentes": [
			{"nome": "1x Cepa Atenuada (M. bovis)", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_rosa.png"},
			{"nome": "1x Seringa Estéril", "icone": "res://sprites/vaccinecomponent/syringe/syringe1.png"},
		],
		"abas": [
			{
				"rotulo": "Sobre",
				"titulo": "SOBRE A VACINA BCG",
				"texto": "Criada em 1921, a BCG é uma vacina viva atenuada, produzida a partir de uma cepa enfraquecida de [i]Mycobacterium bovis[/i]. Seu principal objetivo é proteger crianças contra as formas mais graves da tuberculose, como a meningite tuberculosa e a tuberculose miliar."
			},
			{
				"rotulo": "Patógeno",
				"titulo": "PATÓGENO ALVO",
				"texto": "Bactéria [i]Mycobacterium tuberculosis[/i], também conhecida como bacilo de Koch. Afeta principalmente os pulmões, mas também pode atingir outros órgãos do corpo."
			},
			{
				"rotulo": "Doença",
				"titulo": "SOBRE A TUBERCULOSE",
				"texto": "A tuberculose é uma doença infecciosa transmitida pelo ar, principalmente pela inalação de partículas eliminadas por pessoas com tuberculose ativa ao tossir, falar ou espirrar. Pode causar tosse persistente, febre, suor noturno, cansaço e perda de peso. Em casos graves, pode provocar danos pulmonares e levar à morte."
			},
			{
				"rotulo": "Fato vs. Fake",
				"titulo": "COMBATE À DESINFORMAÇÃO",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] A cicatriz da BCG é sinal de inflamação perigosa, contaminação ou erro na aplicação.\n\n[color=#008947][b]Verdade Científica:[/b][/color] A formação de uma pequena lesão seguida de cicatriz é uma reação esperada da BCG. A ausência de cicatriz, por si só, não significa que a vacina não tenha funcionado, e a revacinação apenas por falta de cicatriz não é recomendada pelo Ministério da Saúde."
			}
		]
	},
	"febre_amarela": {
		"fase_num": "FASE 02",
		"setor": "PEDIATRIA",
		"nome": "Vacina: Febre Amarela",
		"patogeno_curto": "Vírus Amarílico (Arbovírus)",
		"cor": Color("#FFCA28"), # Amarelo
		"cena_fase": "res://phase/phase_2.tscn",
		"componentes": [
			{"nome": "2x Cepa Viral Atenuada 17DD", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_dourada.png"},
			{"nome": "1x Seringa Estéril", "icone": "res://sprites/vaccinecomponent/syringe/syringe1.png"},
		],
		"abas": [
			{
				"rotulo": "Sobre",
				"titulo": "SOBRE A VACINA CONTRA FEBRE AMARELA",
				"texto": "Desenvolvida a partir da cepa 17D, obtida por Max Theiler e Henry Smith na década de 1930, a vacina contra a febre amarela é feita com vírus vivo atenuado. No Brasil, a Fiocruz produz a vacina utilizando a cepa 17DD. Uma única dose garante proteção para a vida toda."
			},
			{
				"rotulo": "Patógeno",
				"titulo": "PATÓGENO ALVO",
				"texto": "Vírus da Febre Amarela (um arbovírus). Após entrar no organismo pela picada do mosquito vetor, o vírus pode se disseminar e atingir principalmente o fígado, entre outros tecidos."
			},
			{
				"rotulo": "Doença",
				"titulo": "SOBRE A FEBRE AMARELA",
				"texto": "A febre amarela é uma doença infecciosa transmitida pela picada de mosquitos infectados. Os sintomas iniciais incluem febre súbita, dor de cabeça, dores no corpo, náuseas e fraqueza. Em uma parcela dos casos, a doença pode evoluir para uma forma grave, com icterícia (pele e olhos amarelados), hemorragias e risco de morte."
			},
			{
				"rotulo": "Fato vs. Fake",
				"titulo": "COMBATE À DESINFORMAÇÃO",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] Matar macacos nas matas ajuda a impedir a propagação da febre amarela.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Macacos não transmitem a febre amarela diretamente para seres humanos. Eles também são vítimas da doença e funcionam como sentinelas, ajudando as autoridades a identificar regiões onde o vírus está circulando."
			}
		]
	},
	"hepatite_b": {
		"fase_num": "FASE 03",
		"setor": "BLOCO OPERATÓRIO",
		"nome": "Vacina: Hepatite B",
		"patogeno_curto": "Vírus da Hepatite B (HBV)",
		"cor": Color("#E53935"), # Vermelho
		"cena_fase": "res://phase/phase_3.tscn",
		"componentes": [
			{"nome": "3x Antígeno Recombinante HBsAg", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_vermelha.png"},
			{"nome": "1x Seringa Estéril", "icone": "res://sprites/vaccinecomponent/syringe/syringe1.png"},
		],
		"abas": [
			{
				"rotulo": "Sobre",
				"titulo": "SOBRE A VACINA CONTRA HEPATITE B",
				"texto": "A vacina contra a hepatite B utiliza o antígeno de superfície do vírus (HBsAg), produzido por tecnologia de DNA recombinante. Essa tecnologia permitiu fabricar uma vacina altamente segura sem utilizar o vírus completo."
			},
			{
				"rotulo": "Patógeno",
				"titulo": "PATÓGENO ALVO",
				"texto": "Vírus da Hepatite B (HBV). É silencioso, altamente contagioso e resistente no ambiente."
			},
			{
				"rotulo": "Doença",
				"titulo": "SOBRE A HEPATITE B",
				"texto": "A hepatite B pode ser transmitida pelo contato com sangue ou outros fluidos corporais infectados, inclusive por relações sexuais e exposição a instrumentos perfurocortantes contaminados. Quando se torna crônica, pode causar cirrose, insuficiência hepática e câncer de fígado."
			},
			{
				"rotulo": "Fato vs. Fake",
				"titulo": "COMBATE À DESINFORMAÇÃO",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] Jovens saudáveis não precisam se preocupar com hepatite B, pois a doença atinge apenas grupos de risco.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Qualquer pessoa não vacinada pode ser infectada ao colocar um piercing, fazer tatuagem, usar alicates de unha não esterilizados ou ter relações sexuais. A vacinação em três doses é a barreira segura."
			}
		]
	},
	"triplice_viral": {
		"fase_num": "FASE 04",
		"setor": "LABORATÓRIO",
		"nome": "Vacina: Tríplice Viral",
		"patogeno_curto": "Vírus do Sarampo, Caxumba e Rubéola",
		"cor": Color("#2196F3"), # Azul
		"cena_fase": "res://phase/phase_4.tscn",
		"componentes": [
			{"nome": "1x Antígeno Viral Sarampo", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_azul.png"},
			{"nome": "1x Antígeno Viral Caxumba", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_azul.png"},
			{"nome": "1x Antígeno Viral Rubéola", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_azul.png"},
			{"nome": "1x Seringa Estéril", "icone": "res://sprites/vaccinecomponent/syringe/syringe1.png"},
		],
		"abas": [
			{
				"rotulo": "Sobre",
				"titulo": "SOBRE A VACINA TRÍPLICE VIRAL",
				"texto": "Desenvolvida na década de 1960, é uma vacina combinada que protege contra três doenças ao mesmo tempo usando vírus enfraquecidos. É uma das maiores responsáveis pela queda da mortalidade infantil global."
			},
			{
				"rotulo": "Patógeno",
				"titulo": "PATÓGENOS ALVO",
				"texto": "Três vírus distintos: o vírus do Sarampo que ataca o sistema respiratório e nervoso; o vírus da Caxumba que ataca glândulas salivares; e o vírus da Rubéola que pode atravessar a placenta na gravidez."
			},
			{
				"rotulo": "Doença",
				"titulo": "SOBRE SARAMPO, CAXUMBA E RUBÉOLA",
				"texto": "Doenças altamente contagiosas transmitidas pelo ar. O Sarampo pode causar pneumonia grave e lesões cerebrais; a Caxumba incha o rosto e pode causar surdez e meningite; a Rubéola em grávidas pode gerar malformações severas nos bebês."
			},
			{
				"rotulo": "Fato vs. Fake",
				"titulo": "COMBATE À DESINFORMAÇÃO",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] A vacina Tríplice Viral tem toxinas que causam Autismo nas crianças.\n\n[color=#008947][b]Verdade Científica:[/b][/color] Não existe relação causal entre a vacinação e o autismo. A alegação surgiu de um estudo falho de 1998 que foi retratado e desmentido por dezenas de pesquisas científicas posteriores."
			}
		]
	},
	"covid19": {
		"fase_num": "FASE 05",
		"setor": "UTI CENTRAL",
		"nome": "Vacina: COVID-19",
		"patogeno_curto": "Coronavírus SARS-CoV-2",
		"cor": Color("#43A047"), # Verde
		"cena_fase": "res://phase/phase_5.tscn",
		"componentes": [
			{"nome": "3x Sequência RNA Mensageiro (mRNA)", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_verde.png"},
			{"nome": "2x Nanopartícula Lipídica Protetora", "icone": "res://sprites/vaccinecomponent/ampoules/ampola_verde.png"},
			{"nome": "Seringa Estéril", "icone": "res://sprites/vaccinecomponent/syringe/syringe1.png"},
		],
		"abas": [
			{
				"rotulo": "Sobre",
				"titulo": "SOBRE A VACINA CONTRA COVID-19",
				"texto": "Fruto de décadas de estudos prévios, usa tecnologia avançada (como o RNA mensageiro). Ela entrega apenas as \"instruções\" para as nossas células criarem defesa contra a proteína Spike, sem precisar introduzir o vírus real no corpo."
			},
			{
				"rotulo": "Patógeno",
				"titulo": "PATÓGENO ALVO",
				"texto": "Vírus SARS-CoV-2. Usa a proteína \"Spike\" (como uma chave) para invadir e multiplicar-se rapidamente nas células dos pulmões e vasos sanguíneos."
			},
			{
				"rotulo": "Doença",
				"titulo": "SOBRE A COVID-19",
				"texto": "A COVID-19 é uma síndrome respiratória severa transmitida pelo ar que pode variar de casos leves até quadros graves com falta de ar, queda de oxigenação, tromboses, insuficiência respiratória e alterações em vários órgãos."
			},
			{
				"rotulo": "Fato vs. Fake",
				"titulo": "COMBATE À DESINFORMAÇÃO",
				"texto": "[color=#E53935][b]Fake News:[/b][/color] As vacinas de RNA mensageiro alteram o DNA humano ou possuem microchips.\n\n[color=#008947][b]Verdade Científica:[/b][/color] O RNA mensageiro não entra no núcleo da célula onde está o DNA e não altera os genes. Além disso, vacinas não contêm componentes eletrônicos; o mRNA é degradado naturalmente após ensinar o sistema imune."
			}
		]
	}
}

@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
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

var ala_atual_id: String = "bcg"
var dados_ala: Dictionary = {}
var aba_ativa_idx: int = 0
var abas_lidas: Array[bool] = [true, false, false, false]
var botoes_abas: Array[Button] = []
var _pode_aceitar_teclado: bool = false

func _ready() -> void:
	get_tree().paused = false
	
	%BackButton.pressed.connect(_on_back_pressed)
	enter_wing_button.pressed.connect(_on_enter_wing_pressed)
	
	_carregar_ala_selecionada()
	_preencher_resumo_lateral()
	_construir_abas_obrigatorias()
	_selecionar_aba(0)
	
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)
	
	# Trava de 0.15s para ignorar o Enter residual da tela de Seleção de Fases
	await get_tree().create_timer(0.15, true).timeout
	_pode_aceitar_teclado = true

func _input(event: InputEvent) -> void:
	if not _pode_aceitar_teclado:
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		# ESC volta imediatamente para a Seleção de Fases
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_on_back_pressed()
			return
		
		# Enter ou Espaço avança pelas 4 abas e, após ler todas, entra na ala
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			# Se o jogador navegou até o botão VOLTAR manualmente, deixa ele funcionar
			if get_viewport().gui_get_focus_owner() == %BackButton:
				return
			
			get_viewport().set_input_as_handled()
			
			# Procura se ainda existe alguma aba não lida (começando pela próxima)
			var proxima_nao_lida := -1
			for offset in range(1, botoes_abas.size()):
				var idx := (aba_ativa_idx + offset) % botoes_abas.size()
				if not abas_lidas[idx]:
					proxima_nao_lida = idx
					break
			
			if proxima_nao_lida != -1:
				_selecionar_aba(proxima_nao_lida)
			elif not enter_wing_button.disabled:
				_on_enter_wing_pressed()
			return
		
		# Setinhas Esquerda / Direita trocam entre as abas
		if event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_selecionar_aba((aba_ativa_idx + 1) % botoes_abas.size())
		elif event.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			_selecionar_aba((aba_ativa_idx - 1 + botoes_abas.size()) % botoes_abas.size())


func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _carregar_ala_selecionada() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		ala_atual_id = config.get_value("sessao", "ala_selecionada", "bcg")
	if not BRIEFING_DB.has(ala_atual_id):
		ala_atual_id = "bcg"
	dados_ala = BRIEFING_DB[ala_atual_id]

func _preencher_resumo_lateral() -> void:
	color_badge.color = dados_ala["cor"]
	sector_tag_label.text = "%s • %s" % [dados_ala["fase_num"], dados_ala["setor"]]
	vaccine_name_label.text = dados_ala["nome"]
	pathogen_name_label.text = dados_ala["patogeno_curto"]
	subtitle_label.text = "%s — %s // LEITURA OBRIGATÓRIA DO PROTOCOLO" % [dados_ala["fase_num"], dados_ala["setor"]]
	
	for child in components_list_vbox.get_children():
		child.queue_free()
	
	for comp in dados_ala["componentes"]:
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		
		var slot_frame := PanelContainer.new()
		slot_frame.custom_minimum_size = Vector2(38, 38)
		slot_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var style_slot := StyleBoxFlat.new()
		style_slot.bg_color = Color(1, 1, 1, 1)
		style_slot.border_width_left = 2
		style_slot.border_width_top = 2
		style_slot.border_width_right = 2
		style_slot.border_width_bottom = 2
		style_slot.border_color = dados_ala["cor"]
		style_slot.set_corner_radius_all(6)
		style_slot.content_margin_left = 3
		style_slot.content_margin_top = 3
		style_slot.content_margin_right = 3
		style_slot.content_margin_bottom = 3
		slot_frame.add_theme_stylebox_override("panel", style_slot)
		
		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var caminho_icone: String = comp["icone"]
		if ResourceLoader.exists(caminho_icone):
			tex_rect.texture = load(caminho_icone)
		else:
			var placeholder := ColorRect.new()
			placeholder.color = Color(dados_ala["cor"].r, dados_ala["cor"].g, dados_ala["cor"].b, 0.25)
			tex_rect.add_child(placeholder)
			placeholder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		
		slot_frame.add_child(tex_rect)
		
		var lbl_comp := Label.new()
		lbl_comp.text = comp["nome"]
		lbl_comp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_comp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl_comp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_comp.add_theme_font_size_override("font_size", 14)
		lbl_comp.add_theme_color_override("font_color", Color("#1C262E"))
		
		linha.add_child(slot_frame)
		linha.add_child(lbl_comp)
		components_list_vbox.add_child(linha)

func _construir_abas_obrigatorias() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	botoes_abas.clear()
	
	var abas: Array = dados_ala["abas"]
	for i in range(abas.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 46)
		# Impede que o foco global roube o estilo da aba ou pule direto para a última aba
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = abas[i]["rotulo"].to_upper()
		btn.add_theme_font_size_override("font_size", 15)
		
		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)
		
		btn.pressed.connect(_selecionar_aba.bind(i))
		tabs_hbox.add_child(btn)
		botoes_abas.append(btn)

func _selecionar_aba(indice: int) -> void:
	aba_ativa_idx = indice
	abas_lidas[indice] = true
	vertical_scroll.scroll_vertical = 0
	
	var abas: Array = dados_ala["abas"]
	var aba_atual: Dictionary = abas[indice]
	
	active_tab_title_label.text = aba_atual["titulo"]
	content_text.text = "[fill]" + aba_atual["texto"] + "[/fill]"
	
	_atualizar_visual_abas_e_regra_de_ouro()

func _atualizar_visual_abas_e_regra_de_ouro() -> void:
	var abas: Array = dados_ala["abas"]
	var total_lidas := 0
	
	for i in range(botoes_abas.size()):
		var btn := botoes_abas[i]
		var lida := abas_lidas[i]
		if lida:
			total_lidas += 1
		
		var prefixo := "✓ " if lida else "○ "
		btn.text = prefixo + abas[i]["rotulo"].to_upper()
		
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 4
		
		if i == aba_ativa_idx:
			style.bg_color = Color("#BBDEFB")
			style.border_color = Color("#1976D2")
		elif lida:
			style.bg_color = Color("#E8F5E9")
			style.border_color = Color("#00C853")
		else:
			style.bg_color = Color("#ECEFF1")
			style.border_color = Color("#90A4AE")
		
		var style_hov := style.duplicate()
		if i != aba_ativa_idx:
			style_hov.bg_color = Color("#E3F2FD")
		
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style_hov)
		btn.add_theme_stylebox_override("focus", style_hov)
		btn.add_theme_stylebox_override("pressed", style_hov)
	
	read_progress_label.text = "LEITURA OBRIGATÓRIA: %d / %d" % [total_lidas, botoes_abas.size()]
	
	if total_lidas == botoes_abas.size():
		enter_wing_button.disabled = false
		enter_wing_button.text = "ENTRAR NA ALA  ▶"
		read_progress_label.add_theme_color_override("font_color", Color("#008947"))
	else:
		enter_wing_button.disabled = true
		enter_wing_button.text = "🔒 LEIA AS 4 ABAS (%d/%d)" % [total_lidas, botoes_abas.size()]
		read_progress_label.add_theme_color_override("font_color", Color("#546E7A"))

func _on_enter_wing_pressed() -> void:
	var cena_destino: String = dados_ala["cena_fase"]
	if ResourceLoader.exists(cena_destino):
		get_tree().change_scene_to_file(cena_destino)
	else:
		push_warning("Cena da fase ainda não criada: " + cena_destino)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_STAGE_SELECT)
