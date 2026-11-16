extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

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
@onready var reset_progress_button: Button = %ResetProgressButton

var confirmando_reset: bool = false

func _ready() -> void:
	get_tree().paused = false
	
	_estilizar_switches_azuis()
	_carregar_configuracoes()
	
	master_slider.value_changed.connect(_on_master_changed)
	music_slider.value_changed.connect(_on_music_changed)
	sfx_slider.value_changed.connect(_on_sfx_changed)
	fullscreen_toggle.toggled.connect(_on_fullscreen_toggled)
	vsync_toggle.toggled.connect(_on_vsync_toggled)
	prologue_toggle.toggled.connect(_on_prologue_toggled)
	accessibility_toggle.toggled.connect(_on_accessibility_toggled)
	reset_progress_button.pressed.connect(_on_reset_progress_pressed)
	%BackButton.pressed.connect(_on_back_pressed)
	
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)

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
	
	if config.load(SAVE_PATH) == OK:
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
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)