extends Node

# --- CONSTANTES ---
const MENU_MUSIC_STREAM: AudioStream = preload("res://audios/musics/Music menu.mp3")
const PHASE_MUSIC_STREAM: AudioStream = preload("res://audios/musics/Music phase.mp3")
const ENDING_MUSIC_STREAM: AudioStream = preload("res://audios/musics/Music ending.mp3")
const PHASE_MUSIC_VOLUME_DB: float = -9.0
const UI_HOVER_COOLDOWN_MS: int = 40

# Efeitos longos de desfecho da fase que devem parar assim que outra trilha iniciar
const OUTCOME_SOUNDS := ["game_win", "game_over", "game_over_time"]

# Dicionário de efeitos sonoros pré-carregados em memória
const SOUNDS: Dictionary = {
	"collect": preload("res://audios/effects/collecting component.wav"),
	"deliver": preload("res://audios/effects/delivering_component_pcm.wav"),
	"damage": preload("res://audios/effects/damage taken.ogg"),
	"shelter": preload("res://audios/effects/entry into the shelter.wav"),
	"debuff_in": preload("res://audios/effects/debuff on.wav"),
	"debuff_out": preload("res://audios/effects/debuff off.wav"),
	"game_over": preload("res://audios/effects/game over.wav"),
	"game_over_time": preload("res://audios/effects/game-over-time.wav"),
	"game_win": preload("res://audios/effects/game win.wav"),
	"ui_click": preload("res://audios/effects/button click.wav"),
	"ui_hover": preload("res://audios/effects/button placket.wav")
}

# --- REPRODUTORES DE MÚSICA DE FUNDO (BGM) ---
var menu_music_player: AudioStreamPlayer
var phase_music_player: AudioStreamPlayer
var ending_music_player: AudioStreamPlayer

# Timestamp do último som de hover/click para evitar disparos duplicados no mesmo instante
var _last_hover_time: int = 0

# Referência ao som de vitória/derrota em reprodução para interrompê-lo ao sair da tela
var _outcome_sfx_player: AudioStreamPlayer = null


func _ready() -> void:
	# Mantém o AudioManager ativo durante a pausa para que sons de UI continuem tocando
	process_mode = Node.PROCESS_MODE_ALWAYS

	menu_music_player = AudioStreamPlayer.new()
	menu_music_player.stream = MENU_MUSIC_STREAM
	menu_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	menu_music_player.bus = "Music"
	add_child(menu_music_player)

	phase_music_player = AudioStreamPlayer.new()
	phase_music_player.stream = PHASE_MUSIC_STREAM
	phase_music_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	phase_music_player.bus = "Music"
	phase_music_player.volume_db = PHASE_MUSIC_VOLUME_DB
	add_child(phase_music_player)

	ending_music_player = AudioStreamPlayer.new()
	ending_music_player.stream = ENDING_MUSIC_STREAM
	ending_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	ending_music_player.bus = "Music"
	add_child(ending_music_player)

	# Injeta automaticamente feedback sonoro nos botões e sliders existentes e futuros
	_connect_ui_controls(get_tree().root)
	get_tree().node_added.connect(_connect_ui_controls)


# ==============================================================================
# CONTROLE DE MÚSICA E EFEITOS SONOROS
# ==============================================================================

# Inicia a música dos menus caso ainda não esteja tocando e encerra as demais trilhas
func play_menu_music() -> void:
	stop_outcome_sfx()
	phase_music_player.stop()
	ending_music_player.stop()
	if not menu_music_player.playing:
		menu_music_player.play()


# Inicia a música da fase caso ainda não esteja tocando e encerra as demais trilhas
func play_phase_music() -> void:
	stop_outcome_sfx()
	menu_music_player.stop()
	ending_music_player.stop()
	if not phase_music_player.playing:
		phase_music_player.play()


# Inicia a trilha exclusiva de encerramento (Epílogo + Créditos finais)
func play_ending_music() -> void:
	stop_outcome_sfx()
	menu_music_player.stop()
	phase_music_player.stop()
	if not ending_music_player.playing:
		ending_music_player.play()


# Interrompe qualquer música de fundo ou jingle de resultado ativo (usado em vitória e Game Over)
func stop_music() -> void:
	stop_outcome_sfx()
	menu_music_player.stop()
	phase_music_player.stop()
	ending_music_player.stop()


# Reinicia a música da fase do começo (usado ao recarregar a fase)
func restart_phase_music() -> void:
	stop_outcome_sfx()
	menu_music_player.stop()
	ending_music_player.stop()
	phase_music_player.stop()
	phase_music_player.play()


# Interrompe a musiquinha de vitória ou Game Over caso ainda esteja tocando
func stop_outcome_sfx() -> void:
	if is_instance_valid(_outcome_sfx_player):
		_outcome_sfx_player.stop()
		_outcome_sfx_player.queue_free()
	_outcome_sfx_player = null


# Reproduz um efeito sonoro temporário no barramento SFX e libera o nó ao finalizar
func play_sfx(sound_name: String, volume_db: float = 0.0) -> AudioStreamPlayer:
	if not SOUNDS.has(sound_name):
		push_warning("AudioManager: Som não encontrado - " + sound_name)
		return null

	# Trava global de 40 ms para impedir hover duplicado (chamada manual + grab_focus)
	if sound_name == "ui_hover":
		var now := Time.get_ticks_msec()
		if now - _last_hover_time < UI_HOVER_COOLDOWN_MS:
			return null
		_last_hover_time = now
	elif sound_name == "ui_click":
		# Impede que um grab_focus disparado logo após um clique toque som de hover junto
		_last_hover_time = Time.get_ticks_msec()

	var sfx_player := AudioStreamPlayer.new()
	sfx_player.stream = SOUNDS[sound_name]
	sfx_player.volume_db = volume_db
	sfx_player.bus = "SFX"
	
	if sound_name in OUTCOME_SOUNDS:
		stop_outcome_sfx()
		_outcome_sfx_player = sfx_player

	add_child(sfx_player)
	sfx_player.play()

	sfx_player.finished.connect(sfx_player.queue_free)
	return sfx_player


# ==============================================================================
# INJEÇÃO GLOBAL DE ÁUDIO DE INTERFACE
# ==============================================================================

# Percorre o nó recebido e seus filhos para conectar sinais de áudio em botões e sliders
func _connect_ui_controls(root_node: Node) -> void:
	if root_node is BaseButton or root_node is Slider:
		_connect_control_signals(root_node)

	for child in root_node.get_children():
		_connect_ui_controls(child)


# Conecta sinais de hover, foco e clique ao controle de interface sem duplicar conexões
func _connect_control_signals(ctrl: Control) -> void:
	var hover_callable := _play_ui_hover.bind(ctrl)

	if not ctrl.mouse_entered.is_connected(hover_callable):
		ctrl.mouse_entered.connect(hover_callable)

	if not ctrl.focus_entered.is_connected(hover_callable):
		ctrl.focus_entered.connect(hover_callable)

	if ctrl is BaseButton and not ctrl.pressed.is_connected(_play_ui_click):
		ctrl.pressed.connect(_play_ui_click)


# Reproduz o som de destaque/foco ignorando botões desabilitados
func _play_ui_hover(ctrl: Control = null) -> void:
	if is_instance_valid(ctrl) and ctrl is BaseButton and ctrl.disabled:
		return
	play_sfx("ui_hover")


# Reproduz o som padrão de confirmação ao clicar em qualquer botão de interface
func _play_ui_click() -> void:
	play_sfx("ui_click")
