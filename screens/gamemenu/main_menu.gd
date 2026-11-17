extends Control

const SCENE_STAGE_SELECT := "res://screens/gamestageselect/stage_select.tscn"
const SCENE_VACCINE_CARD := "res://screens/gamevaccinationcard/vaccine_card.tscn"
const SCENE_TUTORIAL := "res://screens/gametutorial/tutorial.tscn"
const SCENE_OPTIONS := "res://screens/gameoptions/options_menu.tscn"
const SCENE_CREDITS := "res://screens/gamecredits/credits.tscn"
const SCENE_PROLOGUE_MODAL := preload("res://screens/gameprologue/prologue_modal.tscn")
const SAVE_PATH := "user://caderneta_gota.cfg"

@onready var game_logo: TextureRect = %GameLogo
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles

func _ready() -> void:
	get_tree().paused = false
	
	%PlayButton.pressed.connect(_on_play_pressed)
	%VaccineCardButton.pressed.connect(_on_vaccine_card_pressed)
	%TutorialButton.pressed.connect(_on_tutorial_pressed)
	%OptionsButton.pressed.connect(_on_options_pressed)
	%CreditsButton.pressed.connect(_on_credits_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	
	
	# Centraliza a emissão da fumaça roxa na base da tela, independente da resolução
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)
	
	# Aguarda um frame para o container calcular o tamanho real da logo antes de animar
	await get_tree().process_frame
	_animar_logo()

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 30.0, 1.0)

func _animar_logo() -> void:
	game_logo.pivot_offset = game_logo.size / 2.0
	var tween := create_tween().set_loops()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(game_logo, "scale", Vector2(1.03, 1.03), 1.8)
	tween.tween_property(game_logo, "scale", Vector2(1.0, 1.0), 1.8)

func _on_play_pressed() -> void:
	var config := ConfigFile.new()
	var pular_prologo := false
	if config.load(SAVE_PATH) == OK:
		pular_prologo = config.get_value("config", "pular_prologo", false)
	
	if pular_prologo:
		get_tree().change_scene_to_file(SCENE_STAGE_SELECT)
		return
	
	# Esconde os botões do Menu Principal para não roubarem o foco das setinhas!
	$MarginContainer.visible = false # (ajuste para o nome do nó container dos botões do seu main_menu)
	
	var prologo := SCENE_PROLOGUE_MODAL.instantiate()
	add_child(prologo)

func _on_vaccine_card_pressed() -> void:
	_trocar_tela(SCENE_VACCINE_CARD)

func _on_tutorial_pressed() -> void:
	_trocar_tela(SCENE_TUTORIAL)

func _on_options_pressed() -> void:
	_trocar_tela(SCENE_OPTIONS)

func _on_credits_pressed() -> void:
	_trocar_tela(SCENE_CREDITS)

func _on_quit_pressed() -> void:
	get_tree().quit()

func _trocar_tela(caminho_cena: String) -> void:
	if ResourceLoader.exists(caminho_cena):
		get_tree().change_scene_to_file(caminho_cena)
	else:
		push_warning("Cena ainda não criada: " + caminho_cena)
