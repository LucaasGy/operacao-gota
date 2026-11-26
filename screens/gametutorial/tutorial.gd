extends Control

# --- CONSTANTES ---
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"
const TAB_FONT_COLOR := Color("#1C262E")
const SCROLL_SPEED: float = 450.0
const CONTROLS_TOPIC_INDEX: int = 3

# Caminhos dos sprites exibidos nas vitrines dos cartões do tutorial
const TUTORIAL_SPRITES := {
	"collect": "res://sprites/vaccinecomponent/syringe/syringe1.png",
	"tent": "res://sprites/shelters/tenda.png",
	"checkpoint": "res://sprites/vaccinecomponent/ampoules/ampola_rosa.png",
	"virus": "res://sprites/enemies/bluepathogen/idlesprite.png",
	"cloud": "res://sprites/disinformationcloud/spritesnuvem/idle/idle_1.png",
	"debuff": "res://sprites/disinformationcloud/spritesnuvem/idle/idle_1.png",
	"epi": "res://sprites/HUDPhase/shield/shield1.png",
	"research_core": "res://sprites/shelters/researchcore/search_room3.png",
	"medical_room": "res://sprites/shelters/medicalroom/med_room2.png",
	"player": "res://sprites/player/idle/south.png"
}

# Tópicos e cartões explicativos do manual tático (aba 4 é montada dinamicamente com as teclas salvas)
const TUTORIAL_TOPICS := [
	{
		"tab": "1. Missão Básica",
		"color": Color("#1976D2"),
		"cards": [
			{
				"title": "OBJETIVO DA FASE",
				"color": Color("#1976D2"),
				"sprite_key": "collect",
				"badge": "01",
				"text": "Colete a seringa e as ampolas nas [color=#1976D2][b]Salas Médicas[/b][/color] e leve tudo para a [color=#B0B0B0][b]Tenda de Contenção[/b][/color] antes que o tempo acabe. Se você perder suas 3 vidas ou o cronômetro zerar, é Game Over."
			},
			{
				"title": "INVENTÁRIO LIMITADO",
				"color": Color("#008947"),
				"sprite_key": "tent",
				"badge": "1x",
				"text": "Você é ágil, mas só pode carregar [b]1 componente por vez[/b]. Pegou um item? Corra direto para a [color=#B0B0B0][b]Tenda de Contenção[/b][/color] para entregá-lo antes de buscar o próximo."
			},
			{
				"title": "QUEDAS E CHECKPOINTS",
				"color": Color("#F57C00"),
				"sprite_key": "checkpoint",
				"badge": "CP",
				"text": "Se um Vírus te pegar enquanto carrega um item, [b]ele cai no chão[/b] no mesmo lugar. Você renasce na última [color=#1976D2][b]Sala Médica[/b][/color] que visitou (ou na [color=#B0B0B0][b]Tenda[/b][/color], se estiver de mãos vazias) para tentar de novo."
			}
		]
	},
	{
		"tab": "2. Ameaças",
		"color": Color("#E53935"),
		"cards": [
			{
				"title": "VÍRUS E BACTÉRIAS",
				"color": Color("#E53935"),
				"sprite_key": "virus",
				"badge": "-1♥",
				"text": "Patrulham os corredores e tiram [color=#E53935][b]1 vida[/b][/color] ao encostar. Normalmente seguem rotas fixas, mas ficam imprevisíveis e mudam de direção se você estiver sob o efeito da Nuvem."
			},
			{
				"title": "NUVEM DE DESINFORMAÇÃO",
				"color": Color("#7B1FA2"),
				"sprite_key": "cloud",
				"badge": "!",
				"text": "Ela vaga pelas zonas do hospital. Se a Nuvem te ver, vai iniciar uma [color=#7B1FA2][b]perseguição implacável[/b][/color]! A única forma de despistá-la é correndo para dentro de qualquer abrigo."
			},
			{
				"title": "DEBUFF: VISÃO ESCURA",
				"color": Color("#8E24AA"),
				"sprite_key": "debuff",
				"badge": "8s",
				"text": "Se a Nuvem te alcançar, o mapa escurece e os patógenos aceleram por [b]8 segundos[/b]. Sobreviva no escuro até a luz voltar ou corra para um [color=#008947][b]Núcleo de Pesquisa[/b][/color] para se curar na hora."
			}
		]
	},
	{
		"tab": "3. Defesa e Abrigos",
		"color": Color("#008947"),
		"cards": [
			{
				"title": "ESCUDO EPI (3 CARGAS)",
				"color": Color("#008947"),
				"sprite_key": "epi",
				"badge": "3s",
				"text": "Ative para ganhar [b]3 segundos de imunidade[/b] contra os Vírus para cruzar corredores perigosos. [b]Atenção:[/b] O escudo [b]NÃO[/b] impede a Nuvem de te ver ou te perseguir."
			},
			{
				"title": "SALAS MÉDICAS (SAFE ROOMS)",
				"color": Color("#1976D2"),
				"sprite_key": "medical_room",
				"badge": "∞",
				"text": "São abrigos 100% seguros com uso ilimitado. Guardam os componentes da vacina e fazem a Nuvem desistir imediatamente da perseguição assim que você entra."
			},
			{
				"title": "NÚCLEOS DE PESQUISA",
				"color": Color("#00838F"),
				"sprite_key": "research_core",
				"badge": "1x",
				"text": "Entrar aqui limpa instantaneamente a tela escura da Nuvem e corta a perseguição. Porém, use com estratégia: cada [color=#008947][b]núcleo[/b][/color] só pode ser usado [b]1 vez por fase[/b]."
			}
		]
	},
	{
		"tab": "4. Controles",
		"color": Color("#37474F"),
		"cards": []
	}
]

# --- REFERÊNCIAS AOS NÓS ---
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var back_button: Button = %BackButton
@onready var tabs_hbox: HBoxContainer = %TabsHBox
@onready var tutorial_scroll: ScrollContainer = %TutorialScroll
@onready var cards_vbox: VBoxContainer = %CardsVBox

# --- VARIÁVEIS DE ESTADO ---
var current_topic: int = 0
var tab_buttons: Array[Button] = []
var _icon_cache: Dictionary = {}


func _ready() -> void:
	get_tree().paused = false

	back_button.pressed.connect(_on_back_pressed)
	_build_tabs()
	_show_topic(0)

	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)

	await get_tree().process_frame
	back_button.grab_focus()


# Rola suavemente a lista de cartões enquanto Cima/Baixo estiverem pressionados no teclado ou controle
func _process(delta: float) -> void:
	var scroll_axis := Input.get_axis("ui_up", "ui_down")
	if not is_zero_approx(scroll_axis):
		var step := scroll_axis * SCROLL_SPEED * delta
		if absf(step) < 1.0:
			step = signf(step)
		tutorial_scroll.scroll_vertical = maxi(0, tutorial_scroll.scroll_vertical + int(step))


# Alterna tópicos com direcionais horizontais ou L1/R1 e consome Cima/Baixo para rolagem
func _input(event: InputEvent) -> void:
	var viewport := get_viewport()
	if event.is_action_pressed("ui_right") or event.is_action_pressed("ui_tab_next"):
		viewport.set_input_as_handled()
		AudioManager.play_sfx("ui_hover")
		_show_topic((current_topic + 1) % TUTORIAL_TOPICS.size())
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_tab_prev"):
		viewport.set_input_as_handled()
		AudioManager.play_sfx("ui_hover")
		_show_topic((current_topic - 1 + TUTORIAL_TOPICS.size()) % TUTORIAL_TOPICS.size())
	elif event.is_action_pressed("ui_down", true) or event.is_action_pressed("ui_up", true):
		viewport.set_input_as_handled()


# Reposiciona e ajusta a largura da área de emissão das partículas de fundo
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# Cria os botões superiores correspondentes aos tópicos do manual
func _build_tabs() -> void:
	for child in tabs_hbox.get_children():
		child.queue_free()
	tab_buttons.clear()

	for i in range(TUTORIAL_TOPICS.size()):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = TUTORIAL_TOPICS[i]["tab"].to_upper()
		btn.add_theme_font_size_override("font_size", 14)

		btn.add_theme_color_override("font_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_hover_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_focus_color", TAB_FONT_COLOR)
		btn.add_theme_color_override("font_pressed_color", TAB_FONT_COLOR)

		btn.pressed.connect(_show_topic.bind(i))
		tabs_hbox.add_child(btn)
		tab_buttons.append(btn)


# Atualiza o destaque das abas e constrói os cartões do tópico selecionado
func _show_topic(index: int) -> void:
	current_topic = clampi(index, 0, TUTORIAL_TOPICS.size() - 1)
	tutorial_scroll.scroll_vertical = 0

	for i in range(tab_buttons.size()):
		var btn := tab_buttons[i]
		var tab_style := StyleBoxFlat.new()
		tab_style.set_corner_radius_all(8)
		tab_style.border_width_left = 2
		tab_style.border_width_top = 2
		tab_style.border_width_right = 2
		tab_style.border_width_bottom = 4

		if i == current_topic:
			tab_style.bg_color = Color("#BBDEFB")
			tab_style.border_color = Color("#1976D2")
		else:
			tab_style.bg_color = Color("#ECEFF1")
			tab_style.border_color = Color("#90A4AE")

		var hover_style := tab_style.duplicate()
		if i != current_topic:
			hover_style.bg_color = Color("#E3F2FD")

		btn.add_theme_stylebox_override("normal", tab_style)
		btn.add_theme_stylebox_override("hover", hover_style)
		btn.add_theme_stylebox_override("pressed", hover_style)
		btn.add_theme_stylebox_override("focus", tab_style)

	for child in cards_vbox.get_children():
		child.queue_free()

	var cards_list: Array = _build_current_controls_cards() if current_topic == CONTROLS_TOPIC_INDEX else TUTORIAL_TOPICS[current_topic]["cards"]

	for card_data in cards_list:
		var card_color: Color = card_data["color"]
		var card := PanelContainer.new()
		var card_style := StyleBoxFlat.new()
		card_style.bg_color = Color("#F5F9FC")
		card_style.border_width_left = 6
		card_style.border_width_top = 1
		card_style.border_width_right = 1
		card_style.border_width_bottom = 2
		card_style.border_color = card_color
		card_style.set_corner_radius_all(8)
		card_style.content_margin_left = 12
		card_style.content_margin_top = 8
		card_style.content_margin_right = 14
		card_style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", card_style)

		# Layout horizontal: vitrine do sprite à esquerda e texto explicativo à direita
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(hbox)

		var sprite_frame := _create_sprite_showcase(
			card_data.get("sprite_key", ""),
			card_color,
			card_data.get("badge", "•")
		)
		hbox.add_child(sprite_frame)

		var vbox := VBoxContainer.new()
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.add_theme_constant_override("separation", 4)
		hbox.add_child(vbox)

		var title_label := Label.new()
		title_label.text = card_data["title"]
		title_label.add_theme_font_size_override("font_size", 15)
		title_label.add_theme_color_override("font_color", card_color)
		vbox.add_child(title_label)

		var body_label := RichTextLabel.new()
		body_label.bbcode_enabled = true
		body_label.fit_content = true
		body_label.scroll_active = false
		body_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body_label.add_theme_font_size_override("normal_font_size", 14)
		body_label.add_theme_font_size_override("bold_font_size", 14)
		body_label.add_theme_color_override("default_color", Color("#1C262E"))
		body_label.text = card_data["text"]
		vbox.add_child(body_label)

		cards_vbox.add_child(card)


# Carrega o sprite recortando margens transparentes, gera mipmaps e mantém resultado em cache
func _load_smooth_icon(path: String) -> Texture2D:
	if _icon_cache.has(path):
		return _icon_cache[path]

	var texture := load(path) as Texture2D
	if texture == null:
		return null

	var image := texture.get_image()
	if image != null:
		var used_rect := image.get_used_rect()
		if used_rect.has_area() and used_rect.size != image.get_size():
			image = image.get_region(used_rect)

		image.generate_mipmaps()
		var smooth_tex := ImageTexture.create_from_image(image)
		_icon_cache[path] = smooth_tex
		return smooth_tex

	_icon_cache[path] = texture
	return texture


# Monta o quadro lateral do cartão com o sprite do elemento ou um selo textual de fallback
func _create_sprite_showcase(sprite_key: String, border_color: Color, fallback_badge: String) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(60, 60)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var slot_style := StyleBoxFlat.new()
	slot_style.bg_color = Color(1, 1, 1, 1)
	slot_style.border_width_left = 2
	slot_style.border_width_top = 2
	slot_style.border_width_right = 2
	slot_style.border_width_bottom = 4
	slot_style.border_color = border_color
	slot_style.set_corner_radius_all(10)
	slot_style.content_margin_left = 6
	slot_style.content_margin_top = 6
	slot_style.content_margin_right = 6
	slot_style.content_margin_bottom = 6
	frame.add_theme_stylebox_override("panel", slot_style)

	var sprite_path: String = TUTORIAL_SPRITES.get(sprite_key, "")
	if not sprite_path.is_empty() and ResourceLoader.exists(sprite_path):
		var tex_rect := TextureRect.new()
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex_rect.texture = _load_smooth_icon(sprite_path)
		tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		frame.add_child(tex_rect)
	else:
		var badge_label := Label.new()
		badge_label.text = fallback_badge
		badge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_label.add_theme_font_size_override("font_size", 20)
		badge_label.add_theme_color_override("font_color", border_color)
		frame.add_child(badge_label)

	return frame


# Atualiza a aba de Controles em tempo real caso um controle seja conectado ou desconectado
func _on_joy_connection_changed(_device: int, _connected: bool) -> void:
	if current_topic == CONTROLS_TOPIC_INDEX:
		_show_topic(CONTROLS_TOPIC_INDEX)


# Identifica a família do controle conectado para exibir os rótulos corretos na interface
func _get_controller_labels() -> Dictionary:
	var joypads := Input.get_connected_joypads()
	if joypads.is_empty():
		return {
			"label": "Controle",
			"epi": "Quadrado / X",
			"pause": "Options / Menu",
			"accept": "X / A",
			"cancel": "Bola / B",
			"tabs": "L1 / R1"
		}

	var joy_name := Input.get_joy_name(joypads[0]).to_lower()

	if "sony" in joy_name or "playstation" in joy_name or "dualsense" in joy_name or "dualshock" in joy_name or "ps4" in joy_name or "ps5" in joy_name:
		return {
			"label": "Controle PlayStation",
			"epi": "Quadrado",
			"pause": "Options",
			"accept": "X",
			"cancel": "Bola",
			"tabs": "L1 / R1"
		}

	if "nintendo" in joy_name or "switch" in joy_name or "joy-con" in joy_name:
		return {
			"label": "Controle Nintendo",
			"epi": "Y",
			"pause": "+",
			"accept": "B",
			"cancel": "A",
			"tabs": "L / R"
		}

	# Padrão Xbox / XInput (maioria dos controles de PC)
	return {
		"label": "Controle Xbox",
		"epi": "X",
		"pause": "Menu",
		"accept": "A",
		"cancel": "B",
		"tabs": "LB / RB"
	}


# Gera os cartões da aba Controles refletindo as teclas personalizadas e o controle conectado
func _build_current_controls_cards() -> Array:
	var config := ConfigFile.new()
	var has_save := (config.load(SAVE_PATH) == OK)
	var pad := _get_controller_labels()

	var get_keys_text := func(action_id: String, defaults: Array) -> String:
		var key_pair := defaults
		if has_save and config.has_section_key("controles", action_id):
			var saved_value = config.get_value("controles", action_id, defaults)
			if saved_value is Array:
				key_pair = saved_value
		var key_names: Array[String] = []
		for key_code in key_pair:
			if key_code != KEY_NONE:
				key_names.append("[b][%s][/b]" % OS.get_keycode_string(key_code as Key))
		return " ou ".join(key_names) if key_names.size() > 0 else "[b]Não definida[/b]"

	return [
		{
			"title": "MOVIMENTAÇÃO",
			"color": Color("#37474F"),
			"sprite_key": "player",
			"badge": "✥",
			"text": "Use estes comandos para correr furtivamente pelos corredores do hospital.\n• [b]Mover Cima:[/b] %s   |   [b]Mover Baixo:[/b] %s\n• [b]Mover Esquerda:[/b] %s   |   [b]Mover Direita:[/b] %s\n• [b]%s:[/b] [b][Analógico Esquerdo][/b] ou [b][D-Pad][/b]" % [
				get_keys_text.call("up", [KEY_W, KEY_UP]),
				get_keys_text.call("down", [KEY_S, KEY_DOWN]),
				get_keys_text.call("left", [KEY_A, KEY_LEFT]),
				get_keys_text.call("right", [KEY_D, KEY_RIGHT]),
				pad["label"]
			]
		},
		{
			"title": "ATIVAR ESCUDO EPI",
			"color": Color("#008947"),
			"sprite_key": "epi",
			"badge": "EPI",
			"text": "Gaste uma carga do seu traje para ficar invulnerável aos vírus instantaneamente.\n• [b]Teclado:[/b] %s   |   [b]%s:[/b] [b][%s][/b]" % [
				get_keys_text.call("epi", [KEY_SPACE, KEY_E]),
				pad["label"],
				pad["epi"]
			]
		},
		{
			"title": "PAUSAR JOGO E MENUS",
			"color": Color("#546E7A"),
			"sprite_key": "tent",
			"badge": "||",
			"text": "• [b]Pausar Partida:[/b] %s (Teclado)   |   [b][%s][/b] (%s)\n• [b]Navegação:[/b] Setas / Analógico para selecionar, [b][Enter][/b] ou [b][%s][/b] para confirmar, [b][ESC][/b] ou [b][%s][/b] para voltar e [b][%s][/b] para trocar abas." % [
				get_keys_text.call("pause", [KEY_ESCAPE, KEY_P]),
				pad["pause"],
				pad["label"],
				pad["accept"],
				pad["cancel"],
				pad["tabs"]
			]
		}
	]


# Retorna ao Menu Principal
func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
