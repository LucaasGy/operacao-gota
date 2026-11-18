extends Node

# Dicionário guardando todos os efeitos instantâneos pré-carregados
var sounds: Dictionary = {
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

# Função que qualquer script do jogo pode chamar para tocar um som
func play_sfx(sound_name: String, volume_db: float = 0.0) -> void:
	if not sounds.has(sound_name):
		push_warning("AudioManager: Som não encontrado - " + sound_name)
		return
		
	# Cria um tocador temporário invisível
	var player = AudioStreamPlayer.new()
	player.stream = sounds[sound_name]
	player.volume_db = volume_db # Aplica o controle de volume
	
	# Adiciona ao jogo e dá play
	add_child(player)
	player.play()
	
	# Quando o som terminar de tocar, o tocador se deleta sozinho para limpar a memória RAM
	player.finished.connect(player.queue_free)
