extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const ACOES_MAPEAVEIS := [
	{"id": "up", "rotulo": "Mover Cima", "candidatas": ["up", "move_up"], "padroes": [KEY_W, KEY_UP]},
	{"id": "down", "rotulo": "Mover Baixo", "candidatas": ["down", "move_down"], "padroes": [KEY_S, KEY_DOWN]},
	{"id": "left", "rotulo": "Mover Esquerda", "candidatas": ["left", "move_left"], "padroes": [KEY_A, KEY_LEFT]},
	{"id": "right", "rotulo": "Mover Direita", "candidatas": ["right", "move_right"], "padroes": [KEY_D, KEY_RIGHT]},
	{"id": "epi", "rotulo": "Ativar Escudo EPI", "candidatas": ["epi"], "padroes": [KEY_SPACE, KEY_E]},
	{"id": "pause", "rotulo": "Pausar Jogo", "candidatas": ["pause"], "padroes": [KEY_ESCAPE, KEY_P]}
]

@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var master_slider: HSlider = %MasterSlider
@onready var master_percent_label: Label = %MasterPercentLabel
@onready var music_slider: HSlider = %MusicSlider
@onready var music_percent_label: Label = %MusicPercentLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_percent_label: Label = %SfxPercentLabel

@onready var fullscreen_toggle: CheckButton = %FullscreenToggle
@onready var vsync_toggle: CheckButton = %VsyncToggle
@onready var prologue_toggle: CheckButton = %PrologueToggle
@onready var accessibility_toggle: CheckButton = %AccessibilityToggle
@onready var keybinds_grid: GridContainer = %KeybindsGrid
@onready var reset_keys_button: Button = %ResetKeysButton
@onready var reset_progress_button: Button = %ResetProgressButton

var confirmando_reset: bool = false
var modo_overlay: bool = false
signal overlay_fechado
var _snapshot_inicial: Dictionary = {}

# Guarda {"id": String, "slot": int} enquanto aguarda o jogador pressionar uma tecla
var captura_atual: Dictionary = {}
# Estrutura: { "up": [btn_slot_0, btn_slot_1], ... }
var botoes_teclas: Dictionary = {}
# Estrutura: { "up": [KEY_W, KEY_UP], ... }
var teclas_atuais: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if modo_overlay:
		$FallbackBg.visible = false
		$Background.visible = false
		smoke_particles.visible = false
	else:
		get_tree().paused = false
		_ajustar_particulas()
		get_viewport().size_changed.connect(_ajustar_particulas)
	
	_estilizar_switches_azuis()
	_carregar_configuracoes()
	_capturar_snapshot_inicial()
	%CancelButton.pressed.connect(_on_cancel_pressed)
	_construir_grade_teclas()
	
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	prologue_toggle.toggled.connect(_on_prologue_toggled)
	accessibility_toggle.toggled.connect(_on_accessibility_toggled)
	reset_keys_button.pressed.connect(_on_reset_keys_pressed)
	reset_progress_button.pressed.connect(_on_reset_progress_pressed)
	%BackButton.pressed.connect(_on_back_pressed)

func _estilizar_switches_azuis() -> void:
	var tex_on := _criar_textura_switch(true)
	var tex_off := _criar_textura_switch(false)
	
	for toggle: CheckButton in [fullscreen_toggle, vsync_toggle, prologue_toggle, accessibility_toggle]:
		toggle.add_theme_icon_override("checked", tex_on)
		toggle.add_theme_icon_override("unchecked", tex_off)
		toggle.add_theme_icon_override("checked_disabled", tex_on)
		toggle.add_theme_icon_override("unchecked_disabled", tex_off)

func _criar_textura_switch(ligado: bool) -> ImageTexture:
	var w := 52
	var h := 26
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	
	var cor_borda := Color("#0D47A1") if ligado else Color("#546E7A")
	var cor_fundo := Color("#1976D2") if ligado else Color("#B0BEC5")
	var cor_bolinha := Color(1, 1, 1, 1)
	
	var r := h * 0.5
	for y in range(h):
		for x in range(w):
			var cx := clampf(float(x), r, float(w) - r)
			var dist := Vector2(float(x), float(y)).distance_to(Vector2(cx, r - 0.5))
			if dist <= r - 0.5:
				if dist >= r - 2.5:
					img.set_pixel(x, y, cor_borda)
				else:
					img.set_pixel(x, y, cor_fundo)
	
	var centro_bola := Vector2(float(w) - r if ligado else r, r - 0.5)
	var raio_bola := r - 4.5
	for y in range(h):
		for x in range(w):
			if Vector2(float(x), float(y)).distance_to(centro_bola) <= raio_bola:
				img.set_pixel(x, y, cor_bolinha)
	
	return ImageTexture.create_from_image(img)

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _carregar_configuracoes() -> void:
	var config := ConfigFile.new()
	var vol_master := 1.0
	var vol_music := 1.0
	var vol_sfx := 1.0
	var tela_cheia := (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	var vsync_ativo := (DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)
	var pular_prologo := false
	var alto_contraste := false
	var tem_save := (config.load(SAVE_PATH) == OK)
	
	if tem_save:
		vol_master = config.get_value("audio", "master", 1.0)
		vol_music = config.get_value("audio", "music", 1.0)
		vol_sfx = config.get_value("audio", "sfx", 1.0)
		tela_cheia = config.get_value("video", "fullscreen", tela_cheia)
		vsync_ativo = config.get_value("video", "vsync", vsync_ativo)
		pular_prologo = config.get_value("config", "pular_prologo", false)
		alto_contraste = config.get_value("config", "alto_contraste", false)
	
	master_slider.value = vol_master
	music_slider.value = vol_music
	sfx_slider.value = vol_sfx
	_aplicar_bus_volume("Master", vol_master, master_percent_label)
	_aplicar_bus_volume("Music", vol_music, music_percent_label)
	_aplicar_bus_volume("SFX", vol_sfx, sfx_percent_label)
	
	fullscreen_toggle.button_pressed = tela_cheia
	vsync_toggle.button_pressed = vsync_ativo
	prologue_toggle.button_pressed = not pular_prologo
	accessibility_toggle.button_pressed = alto_contraste
	
	for acao in ACOES_MAPEAVEIS:
		var id: String = acao["id"]
		var padroes: Array = acao["padroes"]
		var par_teclas: Array[Key] = [padroes[0], padroes[1]]
		
		if tem_save and config.has_section_key("controles", id):
			var salvo = config.get_value("controles", id, par_teclas)
			if salvo is Array and salvo.size() >= 2:
				par_teclas = [salvo[0] as Key, salvo[1] as Key]
			elif salvo is int:
				par_teclas = [salvo as Key, KEY_NONE]
			_aplicar_teclas_no_input_map(acao["candidatas"], par_teclas)
		else:
			par_teclas = _ler_teclas_atuais_do_input_map(acao["candidatas"], par_teclas)
		
		teclas_atuais[id] = par_teclas

func _construir_grade_teclas() -> void:
	for child in keybinds_grid.get_children():
		child.queue_free()
	botoes_teclas.clear()
	
	var style_key := StyleBoxFlat.new()
	style_key.bg_color = Color("#E3F2FD")
	style_key.border_width_left = 2
	style_key.border_width_top = 2
	style_key.border_width_right = 2
	style_key.border_width_bottom = 4
	style_key.border_color = Color("#1976D2")
	style_key.set_corner_radius_all(8)
	
	var style_key_hov := style_key.duplicate()
	style_key_hov.bg_color = Color("#BBDEFB")
	
	for acao in ACOES_MAPEAVEIS:
		var id: String = acao["id"]
		var linha := HBoxContainer.new()
		linha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha.add_theme_constant_override("separation", 6)
		
		var lbl := Label.new()
		lbl.text = acao["rotulo"]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.11, 0.16, 0.2, 1))
		linha.add_child(lbl)
		
		var lista_btns: Array[Button] = []
		var par: Array = teclas_atuais[id]
		
		for slot in range(2):
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(96, 34)
			btn.focus_mode = Control.FOCUS_ALL
			btn.tooltip_text = "Clique esquerdo para alterar | Clique direito para limpar"
			btn.add_theme_font_size_override("font_size", 13)
			btn.add_theme_color_override("font_color", Color("#0D47A1"))
			btn.add_theme_color_override("font_hover_color", Color("#0D47A1"))
			btn.add_theme_color_override("font_pressed_color", Color("#0D47A1"))
			btn.add_theme_color_override("font_focus_color", Color("#0D47A1"))
			
			btn.add_theme_stylebox_override("normal", style_key)
			btn.add_theme_stylebox_override("hover", style_key_hov)
			btn.add_theme_stylebox_override("pressed", style_key_hov)
			btn.add_theme_stylebox_override("focus", style_key_hov)
			
			btn.text = _formatar_nome_tecla(par[slot])
			btn.pressed.connect(_iniciar_captura_tecla.bind(id, slot))
			btn.gui_input.connect(_on_slot_gui_input.bind(id, slot))
			
			linha.add_child(btn)
			lista_btns.append(btn)
		
		keybinds_grid.add_child(linha)
		botoes_teclas[id] = lista_btns

func _formatar_nome_tecla(keycode: Key) -> String:
	if keycode == KEY_NONE:
		return "---"
	return OS.get_keycode_string(keycode)

func _on_slot_gui_input(event: InputEvent, acao_id: String, slot: int) -> void:
	# Botão direito limpa o slot (mantendo pelo menos uma tecla se possível)
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var par: Array = teclas_atuais[acao_id]
		var outro_slot := 1 - slot
		if par[outro_slot] == KEY_NONE:
			return # Impede deixar a ação totalmente sem nenhuma tecla
		
		par[slot] = KEY_NONE
		teclas_atuais[acao_id] = par
		_aplicar_e_salvar_acao(acao_id, par)
		botoes_teclas[acao_id][slot].text = "---"
		captura_atual.clear()

func _iniciar_captura_tecla(acao_id: String, slot: int) -> void:
	if not captura_atual.is_empty():
		var ant_id: String = captura_atual["id"]
		var ant_slot: int = captura_atual["slot"]
		botoes_teclas[ant_id][ant_slot].text = _formatar_nome_tecla(teclas_atuais[ant_id][ant_slot])
	
	captura_atual = {"id": acao_id, "slot": slot}
	botoes_teclas[acao_id][slot].text = "Tecla..."

func _input(event: InputEvent) -> void:
	if captura_atual.is_empty():
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var acao_id: String = captura_atual["id"]
		var slot: int = captura_atual["slot"]
		var nova_tecla: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode
		
		if nova_tecla != KEY_ESCAPE or acao_id == "pause":
			var par: Array = teclas_atuais[acao_id]
			var outro_slot := 1 - slot
			# Se a tecla escolhida já estava no outro slot da mesma ação, evita duplicar
			if par[outro_slot] == nova_tecla:
				par[outro_slot] = KEY_NONE
				botoes_teclas[acao_id][outro_slot].text = "---"
			
			par[slot] = nova_tecla
			teclas_atuais[acao_id] = par
			_aplicar_e_salvar_acao(acao_id, par)
		
		botoes_teclas[acao_id][slot].text = _formatar_nome_tecla(teclas_atuais[acao_id][slot])
		captura_atual.clear()

func _aplicar_e_salvar_acao(acao_id: String, par_teclas: Array) -> void:
	for acao in ACOES_MAPEAVEIS:
		if acao["id"] == acao_id:
			_aplicar_teclas_no_input_map(acao["candidatas"], par_teclas)
			break
	_salvar_chave("controles", acao_id, par_teclas)

func _ler_teclas_atuais_do_input_map(candidatas: Array, fallback: Array[Key]) -> Array[Key]:
	var encontradas: Array[Key] = []
	for nome_acao: String in candidatas:
		if InputMap.has_action(nome_acao):
			for ev in InputMap.action_get_events(nome_acao):
				if ev is InputEventKey:
					var k: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
					if k != KEY_NONE and not encontradas.has(k):
						encontradas.append(k)
						if encontradas.size() == 2:
							return encontradas
			if encontradas.size() > 0:
				while encontradas.size() < 2:
					encontradas.append(KEY_NONE)
				return encontradas
	return fallback

func _aplicar_teclas_no_input_map(candidatas: Array, par_teclas: Array) -> void:
	for nome_acao: String in candidatas:
		if InputMap.has_action(nome_acao):
			var eventos := InputMap.action_get_events(nome_acao)
			for ev in eventos:
				if ev is InputEventKey:
					InputMap.action_erase_event(nome_acao, ev)
			
			for k in par_teclas:
				if k != KEY_NONE:
					var novo_ev := InputEventKey.new()
					novo_ev.physical_keycode = k
					InputMap.action_add_event(nome_acao, novo_ev)

func _on_reset_keys_pressed() -> void:
	captura_atual.clear()
	for acao in ACOES_MAPEAVEIS:
		var id: String = acao["id"]
		var padroes: Array = acao["padroes"]
		var par: Array[Key] = [padroes[0], padroes[1]]
		teclas_atuais[id] = par
		_aplicar_teclas_no_input_map(acao["candidatas"], par)
		_salvar_chave("controles", id, par)
		if botoes_teclas.has(id):
			botoes_teclas[id][0].text = _formatar_nome_tecla(par[0])
			botoes_teclas[id][1].text = _formatar_nome_tecla(par[1])

func _on_master_changed(valor: float) -> void:
	_aplicar_bus_volume("Master", valor, master_percent_label)
	_salvar_chave("audio", "master", valor)

func _on_music_changed(valor: float) -> void:
	_aplicar_bus_volume("Music", valor, music_percent_label)
	_salvar_chave("audio", "music", valor)

func _on_sfx_changed(valor: float) -> void:
	_aplicar_bus_volume("SFX", valor, sfx_percent_label)
	_salvar_chave("audio", "sfx", valor)

func _aplicar_bus_volume(bus_name: String, linear_val: float, label: Label) -> void:
	label.text = "%d%%" % roundi(linear_val * 100.0)
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_val, 0.0001)))
		AudioServer.set_bus_mute(bus_idx, linear_val <= 0.01)

func _on_fullscreen_toggled(ativado: bool) -> void:
	if ativado:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	_salvar_chave("video", "fullscreen", ativado)

func _on_vsync_toggled(ativado: bool) -> void:
	if ativado:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
	else:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_salvar_chave("video", "vsync", ativado)

func _on_prologue_toggled(ativado: bool) -> void:
	_salvar_chave("config", "pular_prologo", not ativado)

func _on_accessibility_toggled(ativado: bool) -> void:
	_salvar_chave("config", "alto_contraste", ativado)
	get_tree().call_group("virus", "set_accessibility_enabled", ativado)
	get_tree().call_group("cloud", "set_accessibility_enabled", ativado)

func _on_reset_progress_pressed() -> void:
	if not confirmando_reset:
		confirmando_reset = true
		reset_progress_button.text = "CONFIRMAR RESET?"
		return
	
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("progresso", "desbloqueadas", [])
	config.set_value("sessao", "ala_selecionada", "bcg")
	config.save(SAVE_PATH)
	
	confirmando_reset = false
	reset_progress_button.text = "✓ PROGRESSO LIMPO"

func _salvar_chave(secao: String, chave: String, valor: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(secao, chave, valor)
	config.save(SAVE_PATH)

func _on_back_pressed() -> void:
	if modo_overlay:
		overlay_fechado.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file(SCENE_MAIN_MENU)
		
func _capturar_snapshot_inicial() -> void:
	_snapshot_inicial = {
		"master": master_slider.value,
		"music": music_slider.value,
		"sfx": sfx_slider.value,
		"fullscreen": fullscreen_toggle.button_pressed,
		"vsync": vsync_toggle.button_pressed,
		"prologue": prologue_toggle.button_pressed,
		"accessibility": accessibility_toggle.button_pressed,
		"controles": teclas_atuais.duplicate(true)
	}

func _on_cancel_pressed() -> void:
	if not _snapshot_inicial.is_empty():
		_on_master_changed(_snapshot_inicial["master"])
		_on_music_changed(_snapshot_inicial["music"])
		_on_sfx_changed(_snapshot_inicial["sfx"])
		_on_fullscreen_toggled(_snapshot_inicial["fullscreen"])
		_on_vsync_toggled(_snapshot_inicial["vsync"])
		_on_prologue_toggled(_snapshot_inicial["prologue"])
		_on_accessibility_toggled(_snapshot_inicial["accessibility"])
		
		var controles_antigos: Dictionary = _snapshot_inicial["controles"]
		for acao in ACOES_MAPEAVEIS:
			var id: String = acao["id"]
			if controles_antigos.has(id):
				_aplicar_e_salvar_acao(id, controles_antigos[id])
	
	_on_back_pressed()
