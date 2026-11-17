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
@onready var cancel_button: Button = %CancelButton
@onready var back_button: Button = %BackButton

var confirmando_reset: bool = false
var modo_overlay: bool = false
signal overlay_fechado
var _snapshot_inicial: Dictionary = {}

var captura_atual: Dictionary = {}
var botoes_teclas: Dictionary = {}
var teclas_atuais: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	if modo_overlay:
		$FallbackBg.visible = false
		$Background.visible = false
		smoke_particles.visible = false
		reset_progress_button.visible = false
		reset_progress_button.focus_mode = Control.FOCUS_NONE
	else:
		get_tree().paused = false
		_ajustar_particulas()
		get_viewport().size_changed.connect(_ajustar_particulas)
	
	_estilizar_switches_azuis()
	_carregar_configuracoes()
	_capturar_snapshot_inicial()
	_construir_grade_teclas()
	_configurar_sliders_e_vizinhos()
	_configurar_navegacao_grade_e_rodape()
	
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	prologue_toggle.toggled.connect(_on_prologue_toggled)
	accessibility_toggle.toggled.connect(_on_accessibility_toggled)
	reset_keys_button.pressed.connect(_on_reset_keys_pressed)
	reset_progress_button.pressed.connect(_on_reset_progress_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)
	back_button.pressed.connect(_on_save_and_back_pressed)

func _configurar_sliders_e_vizinhos() -> void:
	var pares_sliders := [
		{"slider": master_slider, "label": master_slider.get_parent().get_child(0) as Label, "percent": master_percent_label},
		{"slider": music_slider, "label": music_slider.get_parent().get_child(0) as Label, "percent": music_percent_label},
		{"slider": sfx_slider, "label": sfx_slider.get_parent().get_child(0) as Label, "percent": sfx_percent_label}
	]
	
	var grabber_normal := master_slider.get_theme_icon("grabber")
	
	for item in pares_sliders:
		var s: HSlider = item["slider"]
		var lbl: Label = item["label"]
		var pct: Label = item["percent"]
		
		s.editable = false
		if grabber_normal:
			s.add_theme_icon_override("grabber_disabled", grabber_normal)
		
		# Destaque visual claro na linha inteira quando o cursor do teclado está sobre o volume
		s.focus_entered.connect(func():
			if is_instance_valid(lbl):
				lbl.add_theme_color_override("font_color", Color("#0077CC"))
				lbl.text = "▶ " + lbl.text.trim_prefix("▶ ")
			pct.add_theme_color_override("font_color", Color("#0077CC"))
			_atualizar_visual_slider(s, true, s.editable)
		)
		s.focus_exited.connect(func():
			s.editable = false
			if is_instance_valid(lbl):
				lbl.add_theme_color_override("font_color", Color(0.11, 0.16, 0.2, 1))
				lbl.text = lbl.text.trim_prefix("▶ ")
			pct.add_theme_color_override("font_color", Color("#1976D2"))
			_atualizar_visual_slider(s, false, false)
		)
	
	# Navegação horizontal limpa entre Áudio (esquerda) e Vídeo/Acessibilidade (direita)
	master_slider.focus_neighbor_right = fullscreen_toggle.get_path()
	music_slider.focus_neighbor_right = vsync_toggle.get_path()
	sfx_slider.focus_neighbor_right = prologue_toggle.get_path()
	
	fullscreen_toggle.focus_neighbor_left = master_slider.get_path()
	vsync_toggle.focus_neighbor_left = music_slider.get_path()
	prologue_toggle.focus_neighbor_left = sfx_slider.get_path()
	accessibility_toggle.focus_neighbor_left = sfx_slider.get_path()
	
	# Navegação vertical entre os sliders e o topo da seção de controles
	master_slider.focus_neighbor_bottom = music_slider.get_path()
	music_slider.focus_neighbor_top = master_slider.get_path()
	music_slider.focus_neighbor_bottom = sfx_slider.get_path()
	sfx_slider.focus_neighbor_top = music_slider.get_path()
	sfx_slider.focus_neighbor_bottom = fullscreen_toggle.get_path()
	
	fullscreen_toggle.focus_neighbor_top = sfx_slider.get_path()
	fullscreen_toggle.focus_neighbor_bottom = vsync_toggle.get_path()
	vsync_toggle.focus_neighbor_top = fullscreen_toggle.get_path()
	vsync_toggle.focus_neighbor_bottom = prologue_toggle.get_path()
	prologue_toggle.focus_neighbor_top = vsync_toggle.get_path()
	prologue_toggle.focus_neighbor_bottom = accessibility_toggle.get_path()
	accessibility_toggle.focus_neighbor_top = prologue_toggle.get_path()
	accessibility_toggle.focus_neighbor_bottom = reset_keys_button.get_path()
	reset_keys_button.focus_neighbor_top = accessibility_toggle.get_path()

func _atualizar_visual_slider(slider: HSlider, focado: bool, editando: bool) -> void:
	var track := slider.get_theme_stylebox("slider") as StyleBoxFlat
	if track:
		var nova_track := track.duplicate() as StyleBoxFlat
		if editando:
			nova_track.border_color = Color("#00C853")
			nova_track.border_width_left = 2
			nova_track.border_width_top = 2
			nova_track.border_width_right = 2
			nova_track.border_width_bottom = 2
		elif focado:
			nova_track.border_color = Color("#00B0FF")
			nova_track.border_width_left = 2
			nova_track.border_width_top = 2
			nova_track.border_width_right = 2
			nova_track.border_width_bottom = 2
		else:
			nova_track.border_color = Color(0.56, 0.66, 0.74, 1)
			nova_track.border_width_left = 1
			nova_track.border_width_top = 1
			nova_track.border_width_right = 1
			nova_track.border_width_bottom = 1
		slider.add_theme_stylebox_override("slider", nova_track)
	
	var fill := slider.get_theme_stylebox("grabber_area") as StyleBoxFlat
	if fill:
		var novo_fill := fill.duplicate() as StyleBoxFlat
		if editando:
			novo_fill.bg_color = Color("#00C853")
		elif focado:
			novo_fill.bg_color = Color("#00B0FF")
		else:
			novo_fill.bg_color = Color("#1976D2")
		slider.add_theme_stylebox_override("grabber_area", novo_fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", novo_fill)

func _configurar_navegacao_grade_e_rodape() -> void:
	# Monta a matriz exata das 3 linhas x 4 colunas de botões da grade de teclas:
	# Linha 0: [up_0, up_1, down_0, down_1]
	# Linha 1: [left_0, left_1, right_0, right_1]
	# Linha 2: [epi_0, epi_1, pause_0, pause_1]
	var matriz: Array = []
	for r in range(3):
		var idx_esq := r * 2
		var idx_dir := r * 2 + 1
		if idx_dir < ACOES_MAPEAVEIS.size():
			var id_esq: String = ACOES_MAPEAVEIS[idx_esq]["id"]
			var id_dir: String = ACOES_MAPEAVEIS[idx_dir]["id"]
			matriz.append([
				botoes_teclas[id_esq][0],
				botoes_teclas[id_esq][1],
				botoes_teclas[id_dir][0],
				botoes_teclas[id_dir][1]
			])
	
	for r in range(matriz.size()):
		var linha: Array = matriz[r]
		for c in range(linha.size()):
			var btn: Button = linha[c]
			# Esquerda e Direita ficam estritamente dentro da mesma linha (com wrap-around)
			var col_esq := (c - 1 + linha.size()) % linha.size()
			var col_dir := (c + 1) % linha.size()
			btn.focus_neighbor_left = (linha[col_esq] as Control).get_path()
			btn.focus_neighbor_right = (linha[col_dir] as Control).get_path()
			
			# Cima
			if r == 0:
				btn.focus_neighbor_top = reset_keys_button.get_path()
			else:
				btn.focus_neighbor_top = (matriz[r - 1][c] as Control).get_path()
			
			# Baixo
			if r < matriz.size() - 1:
				btn.focus_neighbor_bottom = (matriz[r + 1][c] as Control).get_path()
			else:
				# Última linha desce conforme a coluna para o botão correspondente do rodapé
				if c <= 1:
					btn.focus_neighbor_bottom = reset_progress_button.get_path()
				elif c == 2:
					btn.focus_neighbor_bottom = cancel_button.get_path()
				else:
					btn.focus_neighbor_bottom = back_button.get_path()
	
	if matriz.size() > 0:
		reset_keys_button.focus_neighbor_bottom = (matriz[0][2] as Control).get_path()
	
	# Trava a navegação horizontal (Esquerda/Direita) exclusivamente entre os 3 botões de baixo
	reset_progress_button.focus_neighbor_left = back_button.get_path()
	reset_progress_button.focus_neighbor_right = cancel_button.get_path()
	
	cancel_button.focus_neighbor_left = reset_progress_button.get_path()
	cancel_button.focus_neighbor_right = back_button.get_path()
	
	back_button.focus_neighbor_left = cancel_button.get_path()
	back_button.focus_neighbor_right = reset_progress_button.get_path()
	
	if matriz.size() > 0:
		var ultima: Array = matriz[matriz.size() - 1]
		for c in range(ultima.size()):
			var btn: Button = ultima[c]
			if modo_overlay:
				# Sem o botão de resetar progresso, divide entre VOLTAR SEM SALVAR e SALVAR E VOLTAR
				btn.focus_neighbor_bottom = cancel_button.get_path() if c <= 1 else back_button.get_path()
			else:																																			
				if c <= 1:
					btn.focus_neighbor_bottom = reset_progress_button.get_path()
				elif c == 2:
					btn.focus_neighbor_bottom = cancel_button.get_path()
				else:
					btn.focus_neighbor_bottom = back_button.get_path()
		
		if modo_overlay:
			cancel_button.focus_neighbor_top = (ultima[1] as Control).get_path()
			back_button.focus_neighbor_top = (ultima[3] as Control).get_path()
		else:
			reset_progress_button.focus_neighbor_top = (ultima[0] as Control).get_path()
			cancel_button.focus_neighbor_top = (ultima[2] as Control).get_path()
			back_button.focus_neighbor_top = (ultima[3] as Control).get_path()
	
	# Trava a navegação horizontal exclusivamente entre os botões visíveis do rodapé
	if modo_overlay:
		cancel_button.focus_neighbor_left = back_button.get_path()
		cancel_button.focus_neighbor_right = back_button.get_path()
		
		back_button.focus_neighbor_left = cancel_button.get_path()
		back_button.focus_neighbor_right = cancel_button.get_path()
	else:
		reset_progress_button.focus_neighbor_left = back_button.get_path()
		reset_progress_button.focus_neighbor_right = cancel_button.get_path()
		
		cancel_button.focus_neighbor_left = reset_progress_button.get_path()
		cancel_button.focus_neighbor_right = back_button.get_path()
		
		back_button.focus_neighbor_left = cancel_button.get_path()
		back_button.focus_neighbor_right = reset_progress_button.get_path()

func _unhandled_input(event: InputEvent) -> void:
	if not captura_atual.is_empty():
		return
	
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			var focado := get_viewport().gui_get_focus_owner()
			if focado is HSlider:
				var slider := focado as HSlider
				slider.editable = not slider.editable
				_atualizar_visual_slider(slider, true, slider.editable)
				get_viewport().set_input_as_handled()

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
	master_percent_label.text = "%d%%" % roundi(vol_master * 100.0)
	music_percent_label.text = "%d%%" % roundi(vol_music * 100.0)
	sfx_percent_label.text = "%d%%" % roundi(vol_sfx * 100.0)
	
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
	
	var style_key_foc := style_key.duplicate()
	style_key_foc.bg_color = Color("#BBDEFB")
	style_key_foc.border_width_left = 3
	style_key_foc.border_width_top = 3
	style_key_foc.border_width_right = 3
	style_key_foc.border_width_bottom = 5
	style_key_foc.border_color = Color("#00B0FF")
	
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
			btn.add_theme_stylebox_override("focus", style_key_foc)
			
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
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var par: Array = teclas_atuais[acao_id]
		var outro_slot := 1 - slot
		if par[outro_slot] == KEY_NONE:
			return
		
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
	master_percent_label.text = "%d%%" % roundi(valor * 100.0)

func _on_music_changed(valor: float) -> void:
	music_percent_label.text = "%d%%" % roundi(valor * 100.0)

func _on_sfx_changed(valor: float) -> void:
	sfx_percent_label.text = "%d%%" % roundi(valor * 100.0)

func _aplicar_bus_volume(bus_name: String, linear_val: float) -> void:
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

func _on_save_and_back_pressed() -> void:
	_aplicar_bus_volume("Master", master_slider.value)
	_aplicar_bus_volume("Music", music_slider.value)
	_aplicar_bus_volume("SFX", sfx_slider.value)
	
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("audio", "master", master_slider.value)
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", sfx_slider.value)
	config.save(SAVE_PATH)
	
	_fechar_ou_voltar()

func _fechar_ou_voltar() -> void:
	if modo_overlay:
		overlay_fechado.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file(SCENE_MAIN_MENU)

func _on_back_pressed() -> void:
	_on_cancel_pressed()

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
		master_slider.value = _snapshot_inicial["master"]
		music_slider.value = _snapshot_inicial["music"]
		sfx_slider.value = _snapshot_inicial["sfx"]
		_aplicar_bus_volume("Master", _snapshot_inicial["master"])
		_aplicar_bus_volume("Music", _snapshot_inicial["music"])
		_aplicar_bus_volume("SFX", _snapshot_inicial["sfx"])
		
		_on_fullscreen_toggled(_snapshot_inicial["fullscreen"])
		_on_vsync_toggled(_snapshot_inicial["vsync"])
		_on_prologue_toggled(_snapshot_inicial["prologue"])
		_on_accessibility_toggled(_snapshot_inicial["accessibility"])
		
		var controles_antigos: Dictionary = _snapshot_inicial["controles"]
		for acao in ACOES_MAPEAVEIS:
			var id: String = acao["id"]
			if controles_antigos.has(id):
				_aplicar_e_salvar_acao(id, controles_antigos[id])
	
	_fechar_ou_voltar()
