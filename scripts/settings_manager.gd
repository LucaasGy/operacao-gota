extends Node

# --- CONSTANTES ---
const SAVE_PATH: String = "user://caderneta_gota.cfg"

# Deve espelhar exatamente os ids e candidatos do options_menu.gd
const MAPPABLE_ACTIONS := [
	{"id": "up", "candidates": ["up", "move_up"]},
	{"id": "down", "candidates": ["down", "move_down"]},
	{"id": "left", "candidates": ["left", "move_left"]},
	{"id": "right", "candidates": ["right", "move_right"]},
	{"id": "epi", "candidates": ["epi"]},
	{"id": "pause", "candidates": ["pause"]}
]

# --- ESTADO GLOBAL DE CONFIGURAÇÕES ---
var high_contrast_enabled: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_and_apply_all()

	# Aplica alto contraste automaticamente em inimigos compatíveis conforme novas fases carregam
	get_tree().node_added.connect(_on_node_added)


# Carrega e aplica áudio, vídeo, controles e acessibilidade salvos em disco
func load_and_apply_all() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return

	_apply_audio_settings(config)
	_apply_video_settings(config)
	_apply_control_settings(config)
	high_contrast_enabled = config.get_value("config", "alto_contraste", false)


# Aplica os volumes salvos nos barramentos Master, Music e SFX
func _apply_audio_settings(config: ConfigFile) -> void:
	apply_bus_volume("Master", config.get_value("audio", "master", 1.0))
	apply_bus_volume("Music", config.get_value("audio", "music", 1.0))
	apply_bus_volume("SFX", config.get_value("audio", "sfx", 1.0))


# Converte volume linear (0.0 a 1.0) para decibéis e silencia o barramento no valor mínimo
func apply_bus_volume(bus_name: String, linear_value: float) -> void:
	var bus_idx := AudioServer.get_bus_index(bus_name)
	if bus_idx != -1:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_value, 0.0001)))
		AudioServer.set_bus_mute(bus_idx, linear_value <= 0.01)


# Aplica tela cheia e V-Sync somente se o jogador já tiver salvo essas preferências
func _apply_video_settings(config: ConfigFile) -> void:
	if config.has_section_key("video", "fullscreen"):
		var is_fullscreen: bool = config.get_value("video", "fullscreen", true)
		apply_fullscreen(is_fullscreen)

	if config.has_section_key("video", "vsync"):
		var is_vsync: bool = config.get_value("video", "vsync", true)
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if is_vsync else DisplayServer.VSYNC_DISABLED
		)


# Alterna entre Tela Cheia e Modo Janela proporcional (~80% da área útil em 16:9 exato)
func apply_fullscreen(enabled: bool) -> void:
	var win := get_window()
	if enabled:
		win.mode = Window.MODE_FULLSCREEN
		return

	win.mode = Window.MODE_WINDOWED

	# Aguarda o Windows/D3D12 finalizar a saída de tela cheia antes de redimensionar
	await get_tree().process_frame
	await get_tree().process_frame

	# Aborta se o jogador voltou para tela cheia durante os frames de transição
	if win.mode != Window.MODE_WINDOWED:
		return

	win.borderless = false

	var screen_idx := DisplayServer.window_get_current_screen()
	var usable_rect := DisplayServer.screen_get_usable_rect(screen_idx)

	# Desconta ~40px da barra de título do Windows e calcula a maior base 16:9 exata
	var max_w: float = usable_rect.size.x * 0.82
	var max_h: float = (usable_rect.size.y - 40.0) * 0.85
	var unit: int = maxi(int(minf(max_w / 16.0, max_h / 9.0)), 40)
	unit -= unit % 2 # Mantém largura e altura pares para evitar distorção subpixel

	win.size = Vector2i(unit * 16, unit * 9)
	win.move_to_center()


# Restaura os atalhos de teclado salvos no InputMap sem apagar eventos de gamepad
func _apply_control_settings(config: ConfigFile) -> void:
	for action in MAPPABLE_ACTIONS:
		var action_id: String = action["id"]
		if not config.has_section_key("controles", action_id):
			continue

		var saved_value: Variant = config.get_value("controles", action_id)
		var key_pair: Array[Key] = []

		if saved_value is Array and saved_value.size() >= 2:
			key_pair = [saved_value[0] as Key, saved_value[1] as Key]
		elif saved_value is int:
			key_pair = [saved_value as Key, KEY_NONE]
		else:
			continue

		apply_keys_to_input_map(action["candidates"], key_pair)


# Substitui apenas os eventos de teclado das ações candidatas no InputMap, preservando o controle
func apply_keys_to_input_map(candidates: Array, key_pair: Array) -> void:
	for action_name: String in candidates:
		if not InputMap.has_action(action_name):
			continue

		for ev in InputMap.action_get_events(action_name):
			if ev is InputEventKey:
				InputMap.action_erase_event(action_name, ev)

		for key_code in key_pair:
			if key_code != KEY_NONE:
				var new_event := InputEventKey.new()
				new_event.physical_keycode = key_code
				InputMap.action_add_event(action_name, new_event)


# Atualiza o estado em memória quando o jogador muda o alto contraste nas Opções
func set_high_contrast(enabled: bool) -> void:
	high_contrast_enabled = enabled


# Garante que nós recém-instanciados com suporte a acessibilidade recebam o alto contraste salvo
func _on_node_added(node: Node) -> void:
	if not high_contrast_enabled:
		return

	if node.has_method("set_accessibility_enabled"):
		node.ready.connect(
			func() -> void:
				if is_instance_valid(node):
					node.call("set_accessibility_enabled", high_contrast_enabled),
			CONNECT_ONE_SHOT
		)
