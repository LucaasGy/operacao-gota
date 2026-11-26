extends Control

# --- CONSTANTES ---
const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_VACCINE_CARD := "res://screens/gamevaccinationcard/vaccine_card.tscn"
const SCENE_TUTORIAL := "res://screens/gametutorial/tutorial.tscn"
const SCENE_OPTIONS := "res://screens/gameoptions/options_menu.tscn"
const SCENE_CREDITS := "res://screens/gamecredits/credits.tscn"
const SCENE_PROLOGUE_MODAL := preload("res://screens/gameprologue/prologue_modal.tscn")
const SAVE_PATH := "user://caderneta_gota.cfg"

# --- REFERÊNCIAS AOS NÓS ---
@onready var game_logo: TextureRect = %GameLogo
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var menu_container: Control = $MarginContainer


func _ready() -> void:
	get_tree().paused = false

	# Garante que a trilha sonora dos menus esteja tocando
	AudioManager.play_menu_music()

	%PlayButton.pressed.connect(_on_play_pressed)
	%VaccineCardButton.pressed.connect(_on_vaccine_card_pressed)
	%TutorialButton.pressed.connect(_on_tutorial_pressed)
	%OptionsButton.pressed.connect(_on_options_pressed)
	%CreditsButton.pressed.connect(_on_credits_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)

	# Centraliza a emissão da fumaça roxa na base da tela, independente da resolução
	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)

	# Aguarda um frame para o container calcular o tamanho real da logo antes de animar
	await get_tree().process_frame
	_animate_logo()


# Reposiciona e ajusta a largura da área de emissão das partículas de fundo
func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 30.0, 1.0)


# Aplica uma animação suave e contínua de pulsação na logo principal
func _animate_logo() -> void:
	game_logo.pivot_offset = game_logo.size * 0.5
	var tween := create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(game_logo, "scale", Vector2(1.03, 1.03), 1.8)
	tween.tween_property(game_logo, "scale", Vector2.ONE, 1.8)


# --- CALLBACKS DOS BOTÕES ---
# Avança direto para o mapa ou exibe o modal de prólogo conforme a preferência salva
func _on_play_pressed() -> void:
	var config := ConfigFile.new()
	var skip_prologue: bool = false
	if config.load(SAVE_PATH) == OK:
		skip_prologue = bool(config.get_value("config", "pular_prologo", false))

	if skip_prologue:
		_change_scene(SCENE_STAGE_SELECT)
		return

	# Oculta os botões do menu para evitar que capturem o foco durante o prólogo
	menu_container.visible = false

	var prologue_instance := SCENE_PROLOGUE_MODAL.instantiate()
	add_child(prologue_instance)


func _on_vaccine_card_pressed() -> void:
	_change_scene(SCENE_VACCINE_CARD)


func _on_tutorial_pressed() -> void:
	_change_scene(SCENE_TUTORIAL)


func _on_options_pressed() -> void:
	_change_scene(SCENE_OPTIONS)


func _on_credits_pressed() -> void:
	_change_scene(SCENE_CREDITS)


func _on_quit_pressed() -> void:
	get_tree().quit()


# Valida a existência da cena de destino antes de realizar a transição
func _change_scene(scene_path: String) -> void:
	if ResourceLoader.exists(scene_path):
		get_tree().change_scene_to_file(scene_path)
	else:
		push_warning("Cena ainda não criada: " + scene_path)
