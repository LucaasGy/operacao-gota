extends Node

# --- CONSTANTES ---
# Interruptor geral: mudar para false para desativar TODOS os hacks do jogo de uma vez
const ENABLED: bool = true

# --- VARIÁVEIS DE ESTADO ---
var ignore_damage: bool = false
var ignore_debuff: bool = false
var ignore_darkness: bool = false


# Informa ao Player se o escurecimento da tela ao receber debuff deve ser ignorada pelo modo debug
func is_darkness_ignored() -> bool:
	return ENABLED and ignore_darkness


# Informa ao Player se o dano de vírus deve ser ignorado pelo modo debug
func is_damage_ignored() -> bool:
	return ENABLED and ignore_damage


# Informa ao Player se o debuff das nuvens deve ser ignorado pelo modo debug
func is_debuff_ignored() -> bool:
	return ENABLED and ignore_debuff


# Processa os atalhos temporários de teste (teclas 1 a 5) apenas durante uma fase ativa
func _unhandled_input(event: InputEvent) -> void:
	if not ENABLED or get_tree().paused:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	var level := _get_level_controller()
	if level == null or not level.timer_active:
		return

	var player: Node = level.player
	if player == null or player.current_lives <= 0:
		return

	match event.keycode:
		# TECLA 1: Liga/desliga imunidade ao dano dos vírus
		KEY_1:
			ignore_damage = not ignore_damage
			print("DEBUG: Imunidade a dano = ", ignore_damage)

		# TECLA 2: Liga/desliga imunidade ao debuff das nuvens (elas continuam perseguindo)
		KEY_2:
			ignore_debuff = not ignore_debuff
			if ignore_debuff and player.is_debuffed:
				player.remove_debuff_at_research_center()
			print("DEBUG: Imunidade ao debuff = ", ignore_debuff)

		# TECLA 3: Perde todas as vidas imediatamente pelo fluxo normal de morte
		KEY_3:
			print("DEBUG: Zerando todas as vidas!")
			ignore_damage = false
			if player.is_shielded:
				player.deactivate_epi()
			player.is_taking_damage = false
			player.current_lives = 1
			player.last_damage_frame = -1
			player.take_damage()

		# TECLA 4: Ganha a fase imediatamente completando os objetivos
		KEY_4:
			print("DEBUG: Forçando vitória da fase!")
			level.delivered_syringes = level.required_syringes
			level.delivered_ampoules = level.required_ampoules
			level.objectives_updated.emit(
				level.delivered_syringes,
				level.required_syringes,
				level.delivered_ampoules,
				level.required_ampoules
			)
			level._on_level_won()

		# TECLA 5: Zera o cronômetro da fase e dispara derrota por tempo
		KEY_5:
			print("DEBUG: Zerando cronômetro!")
			level.time_left = 0.0
			level.time_updated.emit(level.time_left)
			level._on_phase_time_up()
			
		# TECLA 6: Liga/desliga o escurecimento da tela durante o debuff
		KEY_6:
			ignore_darkness = not ignore_darkness
			var show_darkness: bool = player.is_debuffed and not ignore_darkness
			if level.darkness_modulate != null:
				level.darkness_modulate.visible = show_darkness
			if player.vision_light != null:
				player.vision_light.texture_scale = player.debuff_vision_scale
				player.vision_light.enabled = show_darkness
			print("DEBUG: Ignorar escuridão do debuff = ", ignore_darkness)


# Localiza o LevelController na cena atual sem exigir acoplamento direto
func _get_level_controller() -> Node:
	var scene := get_tree().current_scene
	if scene == null:
		return null
	if scene.has_method("_on_level_won"):
		return scene
	for child in scene.get_children():
		if child.has_method("_on_level_won"):
			return child
	return scene.find_child("LevelController", true, false)
