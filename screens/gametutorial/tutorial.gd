extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const TAB_FONT_COLOR := Color("#1C262E")

const SPRITES_TUTORIAL := {
	"coleta": "res://sprites/vaccinecomponent/syringe/syringe1.png",
	"tenda": "res://sprites/shelters/tenda.png",
	"checkpoint": "res://sprites/vaccinecomponent/ampoules/ampola_rosa.png",
	"virus": "res://sprites/enemies/bluepathogen/idlesprite.png",
	"nuvem": "res://sprites/disinformationcloud/spritesnuvem/idle/idle_1.png",
	"debuff": "res://sprites/disinformationcloud/spritesnuvem/idle/idle_1.png",
	"epi": "res://sprites/HUDPhase/shield/shield1.png",
	"nucleo": "res://sprites/shelters/researchcore/search_room3.png",
	"sala_medica": "res://sprites/shelters/medicalroom/med_room2.png",
	"player": "res://sprites/player/idle/south.png"
}

const TOPICOS_TUTORIAL := [
	{
		"aba": "1. Missão Básica",
		"cor": Color("#1976D2"),
		"cards": [
			{
				"titulo": "OBJETIVO DA FASE",
				"cor": Color("#1976D2"),
				"sprite_key": "coleta",
				"badge": "01",
				"texto": "Colete a seringa e as ampolas nas [color=#1976D2][b]Salas Médicas[/b][/color] e leve tudo para a [color=#B0B0B0][b]Tenda de Contenção[/b][/color] antes que o tempo acabe. Se você perder suas 3 vidas ou o cronômetro zerar, é Game Over."
			},
			{
				"titulo": "INVENTÁRIO LIMITADO",
				"cor": Color("#008947"),
				"sprite_key": "tenda",
				"badge": "1x",
				"texto": "Você é ágil, mas só pode carregar [b]1 componente por vez[/b]. Pegou um item? Corra direto para a [color=#B0B0B0][b]Tenda de Contenção[/b][/color] para entregá-lo antes de buscar o próximo."
			},
			{
				"titulo": "QUEDAS E CHECKPOINTS",
				"cor": Color("#F57C00"),
				"sprite_key": "checkpoint",
				"badge": "CP",
				"texto": "Se um Vírus te pegar enquanto carrega um item, [b]ele cai no chão[/b] no mesmo lugar. Você renasce na última [color=#1976D2][b]Sala Médica[/b][/color] que visitou (ou na [color=#B0B0B0][b]Tenda[/b][/color], se estiver de mãos vazias) para tentar de novo."
			}
		]
	},
	{
		"aba": "2. Ameaças",
		"cor": Color("#E53935"),
		"cards": [
			{
				"titulo": "VÍRUS E BACTÉRIAS",
				"cor": Color("#E53935"),
				"sprite_key": "virus",
				"badge": "-1♥",
				"texto": "Patrulham os corredores e tiram [color=#E53935][b]1 vida[/b][/color] ao encostar. Normalmente seguem rotas fixas, mas ficam imprevisíveis e mudam de direção se você estiver sob o efeito da Nuvem."
			},
			{
				"titulo": "NUVEM DE DESINFORMAÇÃO",
				"cor": Color("#7B1FA2"),
				"sprite_key": "nuvem",
				"badge": "!",
				"texto": "Ela vaga pelas zonas do hospital. Se a Nuvem te ver, vai iniciar uma [color=#7B1FA2][b]perseguição implacável[/b][/color]! A única forma de despistá-la é correndo para dentro de qualquer abrigo."
			},
			{
				"titulo": "DEBUFF: VISÃO ESCURA",
				"cor": Color("#8E24AA"),
				"sprite_key": "debuff",
				"badge": "7s",
				"texto": "Se a Nuvem te alcançar, o mapa escurece e os patógenos aceleram por [b]8 segundos[/b]. Sobreviva no escuro até a luz voltar ou corra para um [color=#008947][b]Núcleo de Pesquisa[/b][/color] para se curar na hora."
			}
		]
	},
	{
		"aba": "3. Defesa e Abrigos",
		"cor": Color("#008947"),
		"cards": [
			{
				"titulo": "ESCUDO EPI (3 CARGAS)",
				"cor": Color("#008947"),
				"sprite_key": "epi",
				"badge": "3s",
				"texto": "Ative para ganhar [b]3 segundos de imunidade[/b] contra os Vírus para cruzar corredores perigosos. [b]Atenção:[/b] O escudo [b]NÃO[/b] impede a Nuvem de te ver ou te perseguir."
			},
			{
				"titulo": "SALAS MÉDICAS (SAFE ROOMS)",
				"cor": Color("#1976D2"),
				"sprite_key": "sala_medica",
				"badge": "∞",
				"texto": "São abrigos 100% seguros com uso ilimitado. Guardam os componentes da vacina e fazem a Nuvem desistir imediatamente da perseguição assim que você entra."
			},
			{
				"titulo": "NÚCLEOS DE PESQUISA",
				"cor": Color("#00838F"),
				"sprite_key": "nucleo",
				"badge": "1x",
				"texto": "Entrar aqui limpa instantaneamente a tela escura da Nuvem e corta a perseguição. Porém, use com estratégia: cada [color=#008947][b]núcleo[/b][/color] só pode ser usado [b]1 vez por fase[/b]."
			}
		]
	},
	{
		"aba": "4. Controles",
		"cor": Color("#37474F"),
		"cards": []
	}
]

@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var tabs_hbox: HBoxContainer = %TabsHBox
@onready var tutorial_scroll: ScrollContainer = %TutorialScroll
@onready var cards_vbox: VBoxContainer = %CardsVBox

var topico_atual: int = 0
var botoes_abas: Array[Button] = []

func _ready() -> void:
	get_tree().paused = false
	
	%BackButton.pressed.connect(_on_back_pressed)
	_construir_abas()
	_exibir_topico(0)
	
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)
	
	await get_tree().process_frame
	%BackButton.grab_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_RIGHT:
			get_viewport().set_input_as_handled()
			_exibir_topico((topico_atual + 1) % TOPICOS_TUTORIAL.size())
		elif event.keycode == KEY_LEFT:
			get_viewport().set_input_as_handled()
			_exibir_topico((topico_atual - 1 + TOPICOS_TUTORIAL.size()) % TOPICOS_TUTORIAL.size())
		elif event.keycode == KEY_DOWN:
			tutorial_scroll.scroll_vertical += 48
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_UP:
			tutorial_scroll.scroll_vertical = max(0, tutorial_scroll.scroll_vertical - 48)
			get_viewport().set_input_as_handled()

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _construir_abas() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	botoes_abas.clear()
	
	for i in range(TOPICOS_TUTORIAL.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = TOPICOS_TUTORIAL[i]["aba"].to_upper()
		btn.add_theme_font_size_override("font_size", 14)
		
		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)
		
		btn.pressed.connect(_exibir_topico.bind(i))
		tabs_hbox.add_child(btn)
		botoes_abas.append(btn)

func _exibir_topico(indice: int) -> void:
	topico_atual = clampi(indice, 0, TOPICOS_TUTORIAL.size() - 1)
	tutorial_scroll.scroll_vertical = 0
	
	for i in range(botoes_abas.size()):
		var btn := botoes_abas[i]
		var style := StyleBoxFlat.new()
		style.set_corner_radius_all(8)
		style.border_width_left = 2
		style.border_width_top = 2
		style.border_width_right = 2
		style.border_width_bottom = 4
		
		if i == topico_atual:
			style.bg_color = Color("#BBDEFB")
			style.border_color = Color("#1976D2")
		else:
			style.bg_color = Color("#ECEFF1")
			style.border_color = Color("#90A4AE")
		
		var style_hov := style.duplicate()
		if i != topico_atual:
			style_hov.bg_color = Color("#E3F2FD")
		
		btn.add_theme_stylebox_override("normal", style)
		btn.add_theme_stylebox_override("hover", style_hov)
		btn.add_theme_stylebox_override("pressed", style_hov)
		btn.add_theme_stylebox_override("focus", style)
	
	for child in cards_vbox.get_children():
		child.queue_free()
	
	var lista_cards: Array = TOPICOS_TUTORIAL[topico_atual]["cards"]
	if topico_atual == 3:
		lista_cards = _gerar_cards_controles_atuais()
	
	for info_card in lista_cards:
		var cor_card: Color = info_card["cor"]
		var card := PanelContainer.new()
		var style_c := StyleBoxFlat.new()
		style_c.bg_color = Color("#F5F9FC")
		style_c.border_width_left = 6
		style_c.border_width_top = 1
		style_c.border_width_right = 1
		style_c.border_width_bottom = 2
		style_c.border_color = cor_card
		style_c.set_corner_radius_all(8)
		style_c.content_margin_left = 12
		style_c.content_margin_top = 8
		style_c.content_margin_right = 14
		style_c.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", style_c)
		
		# HBox principal: Vitrine do Sprite (esquerda) + Conteúdo (direita)
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(hbox)
		
		var slot_sprite := _criar_vitrine_sprite(
			info_card.get("sprite_key", ""),
			cor_card,
			info_card.get("badge", "•")
		)
		hbox.add_child(slot_sprite)
		
		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 4)
		hbox.add_child(vbox)
		
		var lbl_titulo := Label.new()
		lbl_titulo.text = info_card["titulo"]
		lbl_titulo.add_theme_font_size_override("font_size", 15)
		lbl_titulo.add_theme_color_override("font_color", cor_card)
		vbox.add_child(lbl_titulo)
		
		var rtl := RichTextLabel.new()
		rtl.bbcode_enabled = true
		rtl.fit_content = true
		rtl.scroll_active = false
		rtl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rtl.add_theme_font_size_override("normal_font_size", 14)
		rtl.add_theme_font_size_override("bold_font_size", 14)
		rtl.add_theme_color_override("default_color", Color("#1C262E"))
		rtl.text = info_card["texto"]
		vbox.add_child(rtl)
		
		cards_vbox.add_child(card)

func _carregar_icone_suave(caminho: String) -> Texture2D:
	var tex := load(caminho) as Texture2D
	if tex == null:
		return null
	
	var img := tex.get_image()
	if img != null:
		# Recorta automaticamente as bordas transparentes vazias ao redor do desenho
		var area_util := img.get_used_rect()
		if area_util.has_area() and area_util.size != img.get_size():
			img = img.get_region(area_util)
		
		img.generate_mipmaps()
		return ImageTexture.create_from_image(img)
	
	return tex


func _criar_vitrine_sprite(sprite_key: String, cor_borda: Color, badge_fallback: String) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(60, 60)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	
	var style_slot := StyleBoxFlat.new()
	style_slot.bg_color = Color(1, 1, 1, 1)
	style_slot.border_width_left = 2
	style_slot.border_width_top = 2
	style_slot.border_width_right = 2
	style_slot.border_width_bottom = 4
	style_slot.border_color = cor_borda
	style_slot.set_corner_radius_all(10)
	style_slot.content_margin_left = 6
	style_slot.content_margin_top = 6
	style_slot.content_margin_right = 6
	style_slot.content_margin_bottom = 6
	frame.add_theme_stylebox_override("panel", style_slot)
	
	var caminho: String = SPRITES_TUTORIAL.get(sprite_key, "")
	if caminho != "" and ResourceLoader.exists(caminho):
		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture = _carregar_icone_suave(caminho)
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		frame.add_child(tex_rect)
	else:
		# Fallback visual elegante caso o arquivo ainda não esteja nesse caminho
		var badge_lbl := Label.new()
		badge_lbl.text = badge_fallback
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 20)
		badge_lbl.add_theme_color_override("font_color", cor_borda)
		frame.add_child(badge_lbl)
	
	return frame

func _gerar_cards_controles_atuais() -> Array:
	var config := ConfigFile.new()
	var tem_save := (config.load(SAVE_PATH) == OK)
	
	var obter_teclas := func(id: String, padroes: Array) -> String:
		var par := padroes
		if tem_save and config.has_section_key("controles", id):
			var salvo = config.get_value("controles", id, padroes)
			if salvo is Array:
				par = salvo
		var nomes: Array[String] = []
		for k in par:
			if k != KEY_NONE:
				nomes.append("[b][%s][/b]" % OS.get_keycode_string(k as Key))
		return " ou ".join(nomes) if nomes.size() > 0 else "[b]Não definida[/b]"
	
	return [
		{
			"titulo": "MOVIMENTAÇÃO",
			"cor": Color("#37474F"),
			"sprite_key": "player",
			"badge": "✥",
			"texto": "Use estas teclas para correr furtivamente pelos corredores do hospital.\n• [b]Mover Cima:[/b] %s   |   [b]Mover Baixo:[/b] %s\n• [b]Mover Esquerda:[/b] %s   |   [b]Mover Direita:[/b] %s" % [
				obter_teclas.call("up", [KEY_W, KEY_UP]),
				obter_teclas.call("down", [KEY_S, KEY_DOWN]),
				obter_teclas.call("left", [KEY_A, KEY_LEFT]),
				obter_teclas.call("right", [KEY_D, KEY_RIGHT])
			]
		},
		{
			"titulo": "ATIVAR ESCUDO EPI",
			"cor": Color("#008947"),
			"sprite_key": "epi",
			"badge": "EPI",
			"texto": "Gaste uma carga do seu traje pressionando %s para ficar invulnerável aos vírus instantaneamente." % [
				obter_teclas.call("epi", [KEY_SPACE, KEY_E])
			]
		},
		{
			"titulo": "PAUSAR JOGO E MENUS",
			"cor": Color("#546E7A"),
			"sprite_key": "tenda",
			"badge": "||",
			"texto": "• [b]Pausar Partida:[/b] Pressione %s a qualquer momento.\n• [b]Navegação:[/b] Use as Setas para seleção, Enter para confirmar, e ESC para voltar telas." % [
				obter_teclas.call("pause", [KEY_ESCAPE, KEY_P])
			]
		}
	]

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
