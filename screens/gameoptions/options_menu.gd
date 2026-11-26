extends Control

# --- SINAIS ---
signal overlay_closed

# --- CONSTANTES ---
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Definição das ações remapeáveis na tela de opções e suas teclas padrão
const MAPPABLE_ACTIONS := [
	{"id": "up", "label": "Mover Cima", "candidates": ["up", "move_up"], "defaults": [KEY_W, KEY_UP]},
	{"id": "down", "label": "Mover Baixo", "candidates": ["down", "move_down"], "defaults": [KEY_S, KEY_DOWN]},
	{"id": "left", "label": "Mover Esquerda", "candidates": ["left", "move_left"], "defaults": [KEY_A, KEY_LEFT]},
	{"id": "right", "label": "Mover Direita", "candidates": ["right", "move_right"], "defaults": [KEY_D, KEY_RIGHT]},
	{"id": "epi", "label": "Ativar Escudo EPI", "candidates": ["epi"], "defaults": [KEY_SPACE, KEY_E]},
	{"id": "pause", "label": "Pausar Jogo", "candidates": ["pause"], "defaults": [KEY_ESCAPE, KEY_P]}
]

# --- REFERÊNCIAS AOS NÓS ---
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

# --- VARIÁVEIS DE ESTADO ---
var is_confirming_reset: bool = false
var is_overlay_mode: bool = false
var current_key_capture: Dictionary = {}
var keybind_buttons: Dictionary = {}
var current_keybinds: Dictionary = {}
var _initial_snapshot: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	if is_overlay_mode:
		# No modo overlay (aberto pelo PauseMenu), oculta fundo próprio e botão de resetar progresso
		$FallbackBg.visible = false
		$Background.visible = false
		smoke_particles.visible = false
		reset_progress_button.visible = false
		reset_progress_button.focus_mode = Control.FOCUS_NONE
	else:
		get_tree().paused = false
		_adjust_particles()
		get_viewport().size_changed.connect(_adjust_particles)

	_style_toggle_switches()
	_load_settings()

	# Aplica imediatamente os volumes carregados nos barramentos de áudio
	SettingsManager.apply_bus_volume("Master", master_slider.value)
	SettingsManager.apply_bus_volume("Music", music_slider.value)
	SettingsManager.apply_bus_volume("SFX", sfx_slider.value)

	_capture_initial_snapshot()
	_build_keybinds_grid()
	_configure_sliders_and_neighbors()
	_configure_grid_and_footer_navigation()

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


# Captura a próxima tecla pressionada quando um slot de remapeamento está em edição
func _input(event: InputEvent) -> void:
	if current_key_capture.is_empty():
		return

	var viewport := get_viewport()

	# Permite cancelar a captura de tecla pelo botão Bola do controle sem ficar travado
	if event.is_action_pressed("ui_cancel") and not (event is InputEventKey):
		viewport.set_input_as_handled()
		var action_id: String = current_key_capture["id"]
		var slot: int = current_key_capture["slot"]
		keybind_buttons[action_id][slot].text = _format_key_name(current_keybinds[action_id][slot])
		current_key_capture.clear()
		return

	if event is InputEventKey and event.pressed and not event.echo:
		viewport.set_input_as_handled()
		var action_id: String = current_key_capture["id"]
		var slot: int = current_key_capture["slot"]
		var new_key: Key = event.physical_keycode if event.physical_keycode != KEY_NONE else event.keycode

		# ESC cancela a captura, exceto quando a própria ação remapeada é "pause"
		if new_key != KEY_ESCAPE or action_id == "pause":
			var key_pair: Array = current_keybinds[action_id]
			var other_slot: int = 1 - slot
			# Evita duplicar a mesma tecla nos dois slots da mesma ação
			if key_pair[other_slot] == new_key:
				key_pair[other_slot] = KEY_NONE
				keybind_buttons[action_id][other_slot].text = "---"

			key_pair[slot] = new_key
			current_keybinds[action_id] = key_pair
			_apply_and_save_action(action_id, key_pair)

		keybind_buttons[action_id][slot].text = _format_key_name(current_keybinds[action_id][slot])
		current_key_capture.clear()


# Alterna o modo de edição de um HSlider focado com Enter/Espaço/X e sai da edição com ESC/Bola
func _unhandled_input(event: InputEvent) -> void:
	if not current_key_capture.is_empty():
		return

	var viewport := get_viewport()
	var focused_control := viewport.gui_get_focus_owner()
	if not (focused_control is HSlider):
		return

	var slider := focused_control as HSlider
	if event.is_action_pressed("ui_accept"):
		slider.editable = not slider.editable
		AudioManager.play_sfx("ui_click")
		_update_slider_visual(slider, true, slider.editable)
		viewport.set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and slider.editable:
		slider.editable = false
		AudioManager.play_sfx("ui_click")
		_update_slider_visual(slider, true, false)
		viewport.set_input_as_handled()


# --- CONFIGURAÇÃO DE VISUAL E NAVEGAÇÃO ---
# Configura destaque visual dos sliders e os vizinhos de foco entre Áudio e Vídeo/Acessibilidade
func _configure_sliders_and_neighbors() -> void:
	var slider_items := [
		{"slider": master_slider, "label": master_slider.get_parent().get_child(0) as Label, "percent": master_percent_label},
		{"slider": music_slider, "label": music_slider.get_parent().get_child(0) as Label, "percent": music_percent_label},
		{"slider": sfx_slider, "label": sfx_slider.get_parent().get_child(0) as Label, "percent": sfx_percent_label}
	]

	var normal_grabber := master_slider.get_theme_icon("grabber")

	for item in slider_items:
		var slider: HSlider = item["slider"]
		var title_label: Label = item["label"]
		var percent_label: Label = item["percent"]

		# Inicia travado para permitir navegação vertical livre até o jogador confirmar edição
		slider.editable = false
		if normal_grabber != null:
			slider.add_theme_icon_override("grabber_disabled", normal_grabber)

		slider.focus_entered.connect(func() -> void:
			if is_instance_valid(title_label):
				title_label.add_theme_color_override("font_color", Color("#0077CC"))
				title_label.text = "▶ " + title_label.text.trim_prefix("▶ ")
			percent_label.add_theme_color_override("font_color", Color("#0077CC"))
			_update_slider_visual(slider, true, slider.editable)
		)
		slider.focus_exited.connect(func() -> void:
			slider.editable = false
			if is_instance_valid(title_label):
				title_label.add_theme_color_override("font_color", Color(0.11, 0.16, 0.2, 1))
				title_label.text = title_label.text.trim_prefix("▶ ")
			percent_label.add_theme_color_override("font_color", Color("#1976D2"))
			_update_slider_visual(slider, false, false)
		)

	# Navegação horizontal entre Áudio (esquerda) e Vídeo/Acessibilidade (direita)
	master_slider.focus_neighbor_right = fullscreen_toggle.get_path()
	music_slider.focus_neighbor_right = vsync_toggle.get_path()
	sfx_slider.focus_neighbor_right = prologue_toggle.get_path()

	fullscreen_toggle.focus_neighbor_left = master_slider.get_path()
	vsync_toggle.focus_neighbor_left = music_slider.get_path()
	prologue_toggle.focus_neighbor_left = sfx_slider.get_path()
	accessibility_toggle.focus_neighbor_left = sfx_slider.get_path()

	# Navegação vertical independente por coluna (Áudio à esquerda, Vídeo/Acessibilidade à direita)
	master_slider.focus_neighbor_bottom = music_slider.get_path()
	music_slider.focus_neighbor_top = master_slider.get_path()
	music_slider.focus_neighbor_bottom = sfx_slider.get_path()
	sfx_slider.focus_neighbor_top = music_slider.get_path()

	fullscreen_toggle.focus_neighbor_bottom = vsync_toggle.get_path()
	vsync_toggle.focus_neighbor_top = fullscreen_toggle.get_path()
	vsync_toggle.focus_neighbor_bottom = prologue_toggle.get_path()
	prologue_toggle.focus_neighbor_top = vsync_toggle.get_path()
	prologue_toggle.focus_neighbor_bottom = accessibility_toggle.get_path()
	accessibility_toggle.focus_neighbor_top = prologue_toggle.get_path()
	accessibility_toggle.focus_neighbor_bottom = reset_keys_button.get_path()
	reset_keys_button.focus_neighbor_top = accessibility_toggle.get_path()


# Atualiza as cores da trilha e do preenchimento do slider conforme estado (normal, focado ou editando)
func _update_slider_visual(slider: HSlider, is_focused: bool, is_editing: bool) -> void:
	var track := slider.get_theme_stylebox("slider") as StyleBoxFlat
	if track != null:
		var new_track := track.duplicate() as StyleBoxFlat
		var border_width: int = 2 if (is_editing or is_focused) else 1
		if is_editing:
			new_track.border_color = Color("#00C853")
		elif is_focused:
			new_track.border_color = Color("#00B0FF")
		else:
			new_track.border_color = Color(0.56, 0.66, 0.74, 1)

		new_track.border_width_left = border_width
		new_track.border_width_top = border_width
		new_track.border_width_right = border_width
		new_track.border_width_bottom = border_width
		slider.add_theme_stylebox_override("slider", new_track)

	var fill := slider.get_theme_stylebox("grabber_area") as StyleBoxFlat
	if fill != null:
		var new_fill := fill.duplicate() as StyleBoxFlat
		if is_editing:
			new_fill.bg_color = Color("#00C853")
		elif is_focused:
			new_fill.bg_color = Color("#00B0FF")
		else:
			new_fill.bg_color = Color("#1976D2")
		slider.add_theme_stylebox_override("grabber_area", new_fill)
		slider.add_theme_stylebox_override("grabber_area_highlight", new_fill)


# Define a navegação por teclado da grade de remapeamento (3x4) e dos botões visíveis do rodapé
func _configure_grid_and_footer_navigation() -> void:
	# Matriz de 3 linhas x 4 colunas: [up_0, up_1, down_0, down_1], [left/right], [epi/pause]
	var grid_matrix: Array = []
	for r in range(3):
		var left_idx := r * 2
		var right_idx := r * 2 + 1
		if right_idx < MAPPABLE_ACTIONS.size():
			var left_id: String = MAPPABLE_ACTIONS[left_idx]["id"]
			var right_id: String = MAPPABLE_ACTIONS[right_idx]["id"]
			grid_matrix.append([
				keybind_buttons[left_id][0],
				keybind_buttons[left_id][1],
				keybind_buttons[right_id][0],
				keybind_buttons[right_id][1]
			])

	for r in range(grid_matrix.size()):
		var row: Array = grid_matrix[r]
		for c in range(row.size()):
			var btn: Button = row[c]
			var left_col := (c - 1 + row.size()) % row.size()
			var right_col := (c + 1) % row.size()
			btn.focus_neighbor_left = (row[left_col] as Control).get_path()
			btn.focus_neighbor_right = (row[right_col] as Control).get_path()

			# Navegação para cima (esquerda sobe para Efeitos Sonoros, direita sobe para Padrão Teclas)
			if r == 0:
				btn.focus_neighbor_top = sfx_slider.get_path() if c <= 1 else reset_keys_button.get_path()
			else:
				btn.focus_neighbor_top = (grid_matrix[r - 1][c] as Control).get_path()

			# Navegação para baixo (entre linhas ou para os botões do rodapé na última linha)
			if r < grid_matrix.size() - 1:
				btn.focus_neighbor_bottom = (grid_matrix[r + 1][c] as Control).get_path()
			elif is_overlay_mode:
				btn.focus_neighbor_bottom = cancel_button.get_path() if c <= 1 else back_button.get_path()
			else:
				if c <= 1:
					btn.focus_neighbor_bottom = reset_progress_button.get_path()
				elif c == 2:
					btn.focus_neighbor_bottom = cancel_button.get_path()
				else:
					btn.focus_neighbor_bottom = back_button.get_path()

	if grid_matrix.size() > 0:
		sfx_slider.focus_neighbor_bottom = (grid_matrix[0][0] as Control).get_path()
		reset_keys_button.focus_neighbor_bottom = (grid_matrix[0][2] as Control).get_path()

		var last_row: Array = grid_matrix[grid_matrix.size() - 1]
		if is_overlay_mode:
			cancel_button.focus_neighbor_top = (last_row[1] as Control).get_path()
			back_button.focus_neighbor_top = (last_row[3] as Control).get_path()
		else:
			reset_progress_button.focus_neighbor_top = (last_row[0] as Control).get_path()
			cancel_button.focus_neighbor_top = (last_row[2] as Control).get_path()
			back_button.focus_neighbor_top = (last_row[3] as Control).get_path()

	# Mantém a navegação horizontal do rodapé restrita aos botões visíveis
	if is_overlay_mode:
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


# Gera e aplica ícones personalizados no estilo switch aos CheckButtons
func _style_toggle_switches() -> void:
	var tex_on := _create_switch_texture(true)
	var tex_off := _create_switch_texture(false)

	for toggle: CheckButton in [fullscreen_toggle, vsync_toggle, prologue_toggle, accessibility_toggle]:
		toggle.add_theme_icon_override("checked", tex_on)
		toggle.add_theme_icon_override("unchecked", tex_off)
		toggle.add_theme_icon_override("checked_disabled", tex_on)
		toggle.add_theme_icon_override("unchecked_disabled", tex_off)


# Desenha proceduralmente a textura de um botão switch (ligado ou desligado)
func _create_switch_texture(is_on: bool) -> ImageTexture:
	var width := 52
	var height := 26
	var img := Image.create(width, height, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var border_color := Color("#0D47A1") if is_on else Color("#546E7A")
	var bg_color := Color("#1976D2") if is_on else Color("#B0BEC5")
	var knob_color := Color(1, 1, 1, 1)

	var radius := height * 0.5
	for y in range(height):
		for x in range(width):
			var clamped_x := clampf(float(x), radius, float(width) - radius)
			var dist := Vector2(float(x), float(y)).distance_to(Vector2(clamped_x, radius - 0.5))
			if dist <= radius - 0.5:
				img.set_pixel(x, y, border_color if dist >= radius - 2.5 else bg_color)

	var knob_center := Vector2(float(width) - radius if is_on else radius, radius - 0.5)
	var knob_radius := radius - 4.5
	for y in range(height):
		for x in range(width):
			if Vector2(float(x), float(y)).distance_to(knob_center) <= knob_radius:
				img.set_pixel(x, y, knob_color)

	return ImageTexture.create_from_image(img)


# Reposiciona as partículas de fundo conforme o tamanho atual da viewport
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# --- CARREGAMENTO, PERSISTÊNCIA E SNAPSHOT ---
# Carrega preferências salvas de áudio, vídeo, acessibilidade e controles
func _load_settings() -> void:
	var config := ConfigFile.new()
	var vol_master := 1.0
	var vol_music := 1.0
	var vol_sfx := 1.0
	var is_fullscreen := (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	var is_vsync_enabled := (DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED)
	var skip_prologue := false
	var is_high_contrast := false
	var has_save := (config.load(SAVE_PATH) == OK)

	if has_save:
		vol_master = config.get_value("audio", "master", 1.0)
		vol_music = config.get_value("audio", "music", 1.0)
		vol_sfx = config.get_value("audio", "sfx", 1.0)
		is_fullscreen = config.get_value("video", "fullscreen", is_fullscreen)
		is_vsync_enabled = config.get_value("video", "vsync", is_vsync_enabled)
		skip_prologue = config.get_value("config", "pular_prologo", false)
		is_high_contrast = config.get_value("config", "alto_contraste", false)

	master_slider.value = vol_master
	music_slider.value = vol_music
	sfx_slider.value = vol_sfx
	master_percent_label.text = "%d%%" % roundi(vol_master * 100.0)
	music_percent_label.text = "%d%%" % roundi(vol_music * 100.0)
	sfx_percent_label.text = "%d%%" % roundi(vol_sfx * 100.0)

	fullscreen_toggle.button_pressed = is_fullscreen
	vsync_toggle.button_pressed = is_vsync_enabled
	prologue_toggle.button_pressed = not skip_prologue
	accessibility_toggle.button_pressed = is_high_contrast

	for action in MAPPABLE_ACTIONS:
		var action_id: String = action["id"]
		var defaults: Array = action["defaults"]
		var key_pair: Array[Key] = [defaults[0], defaults[1]]

		if has_save and config.has_section_key("controles", action_id):
			var saved_value = config.get_value("controles", action_id, key_pair)
			if saved_value is Array and saved_value.size() >= 2:
				key_pair = [saved_value[0] as Key, saved_value[1] as Key]
			elif saved_value is int:
				key_pair = [saved_value as Key, KEY_NONE]
			SettingsManager.apply_keys_to_input_map(action["candidates"], key_pair)
		else:
			key_pair = _read_current_keys_from_input_map(action["candidates"], key_pair)

		current_keybinds[action_id] = key_pair


# Constrói a grade visual com 2 slots de tecla para cada ação remapeável
func _build_keybinds_grid() -> void:
	for child in keybinds_grid.get_children():
		child.queue_free()
	keybind_buttons.clear()

	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color("#E3F2FD")
	key_style.border_width_left = 2
	key_style.border_width_top = 2
	key_style.border_width_right = 2
	key_style.border_width_bottom = 4
	key_style.border_color = Color("#1976D2")
	key_style.set_corner_radius_all(8)

	var key_hover_style := key_style.duplicate()
	key_hover_style.bg_color = Color("#BBDEFB")

	var key_focus_style := key_style.duplicate()
	key_focus_style.bg_color = Color("#BBDEFB")
	key_focus_style.border_width_left = 3
	key_focus_style.border_width_top = 3
	key_focus_style.border_width_right = 3
	key_focus_style.border_width_bottom = 5
	key_focus_style.border_color = Color("#00B0FF")

	for action in MAPPABLE_ACTIONS:
		var action_id: String = action["id"]
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 6)

		var action_label := Label.new()
		action_label.text = action["label"]
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_label.add_theme_font_size_override("font_size", 14)
		action_label.add_theme_color_override("font_color", Color(0.11, 0.16, 0.2, 1))
		row.add_child(action_label)

		var row_buttons: Array[Button] = []
		var key_pair: Array = current_keybinds[action_id]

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

			btn.add_theme_stylebox_override("normal", key_style)
			btn.add_theme_stylebox_override("hover", key_hover_style)
			btn.add_theme_stylebox_override("pressed", key_hover_style)
			btn.add_theme_stylebox_override("focus", key_focus_style)

			btn.text = _format_key_name(key_pair[slot])
			btn.pressed.connect(_start_key_capture.bind(action_id, slot))
			btn.gui_input.connect(_on_slot_gui_input.bind(action_id, slot))

			row.add_child(btn)
			row_buttons.append(btn)

		keybinds_grid.add_child(row)
		keybind_buttons[action_id] = row_buttons


# Formata o código da tecla para exibição no botão (ou "---" quando o slot estiver vazio)
func _format_key_name(keycode: Key) -> String:
	if keycode == KEY_NONE:
		return "---"
	return OS.get_keycode_string(keycode)


# Permite limpar um slot secundário com o botão direito, impedindo deixar a ação sem nenhuma tecla
func _on_slot_gui_input(event: InputEvent, action_id: String, slot: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		var key_pair: Array = current_keybinds[action_id]
		var other_slot: int = 1 - slot
		if key_pair[other_slot] == KEY_NONE:
			return

		key_pair[slot] = KEY_NONE
		current_keybinds[action_id] = key_pair
		_apply_and_save_action(action_id, key_pair)
		keybind_buttons[action_id][slot].text = "---"
		current_key_capture.clear()


# Coloca o botão clicado em modo de escuta para capturar a nova tecla
func _start_key_capture(action_id: String, slot: int) -> void:
	if not current_key_capture.is_empty():
		var prev_id: String = current_key_capture["id"]
		var prev_slot: int = current_key_capture["slot"]
		keybind_buttons[prev_id][prev_slot].text = _format_key_name(current_keybinds[prev_id][prev_slot])

	current_key_capture = {"id": action_id, "slot": slot}
	keybind_buttons[action_id][slot].text = "Tecla..."


# Aplica o par de teclas da ação no InputMap e salva a alteração em disco
func _apply_and_save_action(action_id: String, key_pair: Array) -> void:
	for action in MAPPABLE_ACTIONS:
		if action["id"] == action_id:
			SettingsManager.apply_keys_to_input_map(action["candidates"], key_pair)
			break
	_save_config_value("controles", action_id, key_pair)


# Lê até 2 teclas já configuradas no InputMap como valor inicial caso não haja save
func _read_current_keys_from_input_map(candidates: Array, fallback: Array[Key]) -> Array[Key]:
	var found_keys: Array[Key] = []
	for action_name: String in candidates:
		if InputMap.has_action(action_name):
			for ev in InputMap.action_get_events(action_name):
				if ev is InputEventKey:
					var key_code: Key = ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
					if key_code != KEY_NONE and not found_keys.has(key_code):
						found_keys.append(key_code)
						if found_keys.size() == 2:
							return found_keys
			if found_keys.size() > 0:
				while found_keys.size() < 2:
					found_keys.append(KEY_NONE)
				return found_keys
	return fallback


# --- CALLBACKS DE CONTROLES E OPÇÕES ---
# Restaura todas as teclas remapeáveis para seus valores padrão e salva em lote
func _on_reset_keys_pressed() -> void:
	current_key_capture.clear()
	var config := ConfigFile.new()
	config.load(SAVE_PATH)

	for action in MAPPABLE_ACTIONS:
		var action_id: String = action["id"]
		var defaults: Array = action["defaults"]
		var key_pair: Array[Key] = [defaults[0], defaults[1]]
		current_keybinds[action_id] = key_pair
		SettingsManager.apply_keys_to_input_map(action["candidates"], key_pair)
		config.set_value("controles", action_id, key_pair)
		if keybind_buttons.has(action_id):
			keybind_buttons[action_id][0].text = _format_key_name(key_pair[0])
			keybind_buttons[action_id][1].text = _format_key_name(key_pair[1])

	config.save(SAVE_PATH)


func _on_master_changed(value: float) -> void:
	master_percent_label.text = "%d%%" % roundi(value * 100.0)
	SettingsManager.apply_bus_volume("Master", value)


func _on_music_changed(value: float) -> void:
	music_percent_label.text = "%d%%" % roundi(value * 100.0)
	SettingsManager.apply_bus_volume("Music", value)


func _on_sfx_changed(value: float) -> void:
	sfx_percent_label.text = "%d%%" % roundi(value * 100.0)
	SettingsManager.apply_bus_volume("SFX", value)


func _on_fullscreen_toggled(enabled: bool) -> void:
	SettingsManager.apply_fullscreen(enabled)
	_save_config_value("video", "fullscreen", enabled)


func _on_vsync_toggled(enabled: bool) -> void:
	DisplayServer.window_set_vsync_mode(
		DisplayServer.VSYNC_ENABLED if enabled else DisplayServer.VSYNC_DISABLED
	)
	_save_config_value("video", "vsync", enabled)


func _on_prologue_toggled(enabled: bool) -> void:
	_save_config_value("config", "pular_prologo", not enabled)


func _on_accessibility_toggled(enabled: bool) -> void:
	_save_config_value("config", "alto_contraste", enabled)
	SettingsManager.set_high_contrast(enabled)
	get_tree().call_group("virus", "set_accessibility_enabled", enabled)


# Exige dupla confirmação antes de limpar o progresso salvo do jogador
func _on_reset_progress_pressed() -> void:
	if not is_confirming_reset:
		is_confirming_reset = true
		reset_progress_button.text = "CONFIRMAR RESET?"
		return

	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("progresso", "desbloqueadas", [])
	config.set_value("sessao", "ala_selecionada", "bcg")
	config.save(SAVE_PATH)

	is_confirming_reset = false
	reset_progress_button.text = "✓ PROGRESSO LIMPO"


# Atualiza uma chave específica no arquivo de configurações preservando as demais seções
func _save_config_value(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value(section, key, value)
	config.save(SAVE_PATH)


# Persiste os volumes ajustados nos sliders e encerra a tela de Opções
func _on_save_and_back_pressed() -> void:
	SettingsManager.apply_bus_volume("Master", master_slider.value)
	SettingsManager.apply_bus_volume("Music", music_slider.value)
	SettingsManager.apply_bus_volume("SFX", sfx_slider.value)

	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("audio", "master", master_slider.value)
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", sfx_slider.value)
	config.save(SAVE_PATH)

	_close_or_return()


# Fecha o overlay sobre o PauseMenu ou retorna ao Menu Principal
func _close_or_return() -> void:
	if is_overlay_mode:
		overlay_closed.emit()
		queue_free()
	else:
		get_tree().change_scene_to_file(SCENE_MAIN_MENU)


# Mantido como ponto de entrada externo (usado pelo ui_keyboard_nav ao pressionar ESC no overlay)
func _on_back_pressed() -> void:
	_on_cancel_pressed()


# Salva uma cópia do estado inicial da tela para permitir reversão em "Voltar sem Salvar"
func _capture_initial_snapshot() -> void:
	_initial_snapshot = {
		"master": master_slider.value,
		"music": music_slider.value,
		"sfx": sfx_slider.value,
		"fullscreen": fullscreen_toggle.button_pressed,
		"vsync": vsync_toggle.button_pressed,
		"prologue": prologue_toggle.button_pressed,
		"accessibility": accessibility_toggle.button_pressed,
		"controls": current_keybinds.duplicate(true)
	}


# Restaura todas as configurações para o estado anterior à abertura do menu
func _on_cancel_pressed() -> void:
	if not _initial_snapshot.is_empty():
		master_slider.value = _initial_snapshot["master"]
		music_slider.value = _initial_snapshot["music"]
		sfx_slider.value = _initial_snapshot["sfx"]
		SettingsManager.apply_bus_volume("Master", _initial_snapshot["master"])
		SettingsManager.apply_bus_volume("Music", _initial_snapshot["music"])
		SettingsManager.apply_bus_volume("SFX", _initial_snapshot["sfx"])

		if fullscreen_toggle.button_pressed != _initial_snapshot["fullscreen"]:
			_on_fullscreen_toggled(_initial_snapshot["fullscreen"])
		_on_vsync_toggled(_initial_snapshot["vsync"])
		_on_prologue_toggled(_initial_snapshot["prologue"])
		_on_accessibility_toggled(_initial_snapshot["accessibility"])

		var config := ConfigFile.new()
		config.load(SAVE_PATH)
		var previous_controls: Dictionary = _initial_snapshot["controls"]
		for action in MAPPABLE_ACTIONS:
			var action_id: String = action["id"]
			if previous_controls.has(action_id):
				SettingsManager.apply_keys_to_input_map(action["candidates"], previous_controls[action_id])
				config.set_value("controles", action_id, previous_controls[action_id])
		config.save(SAVE_PATH)

	_close_or_return()
