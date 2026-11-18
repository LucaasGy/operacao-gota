extends Control

# --- CONSTANTES ---
const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SCENE_BRIEFING := "res://screens/gamestagebriefing/stage_briefing.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const TEX_COMPLETED: Texture2D = preload("res://sprites/gamemenu/completed.png")
const TEX_CURRENT: Texture2D = preload("res://sprites/gamemenu/syringe2.png")
const TEX_LOCKED: Texture2D = preload("res://sprites/gamemenu/locked.png")

# Configuração espacial e identidade visual das 5 alas no mapa do hospital
const MAP_WINGS := [
	{
		"id": "bcg",
		"number": "01",
		"floor": "1º ANDAR",
		"name": "Recepção",
		"vaccine": "Tuberculose",
		"color": Color("#EC407A"), # Rosa
		"rel_pos": Vector2(0.14, 0.66)
	},
	{
		"id": "febre_amarela",
		"number": "02",
		"floor": "2º ANDAR",
		"name": "Pediatria",
		"vaccine": "Febre Amarela",
		"color": Color("#FFCA28"), # Amarelo
		"rel_pos": Vector2(0.32, 0.42)
	},
	{
		"id": "hepatite_b",
		"number": "03",
		"floor": "3º ANDAR",
		"name": "Bloco Operatório",
		"vaccine": "Hepatite B",
		"color": Color("#E53935"), # Vermelho
		"rel_pos": Vector2(0.50, 0.62)
	},
	{
		"id": "triplice_viral",
		"number": "04",
		"floor": "4º ANDAR",
		"name": "Laboratório",
		"vaccine": "Tríplice Viral",
		"color": Color("#2196F3"), # Azul
		"rel_pos": Vector2(0.68, 0.38)
	},
	{
		"id": "covid19",
		"number": "05",
		"floor": "5º ANDAR",
		"name": "UTI Central",
		"vaccine": "COVID-19",
		"color": Color("#43A047"), # Verde
		"rel_pos": Vector2(0.86, 0.56)
	}
]

# --- REFERÊNCIAS AOS NÓS ---
@onready var nodes_canvas: Control = %NodesCanvas
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var legend_label: Label = %LegendLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_title_label: Label = %LoadingTitleLabel
@onready var loading_progress_bar: ProgressBar = %LoadingProgressBar

# --- VARIÁVEIS DE ESTADO ---
var completed_vaccines: Array[String] = []
var is_loading_briefing: bool = false
var pulse_tween: Tween


func _ready() -> void:
	get_tree().paused = false
	%BackButton.pressed.connect(_on_back_pressed)

	_load_progress()
	_adjust_particles()
	get_viewport().size_changed.connect(_adjust_particles)

	await get_tree().process_frame
	_draw_map()
	nodes_canvas.resized.connect(_draw_map)


func _adjust_particles() -> void:
	var screen_size := get_viewport_rect().size
	smoke_particles.position = Vector2(screen_size.x * 0.5, screen_size.y)
	var particle_material := smoke_particles.process_material as ParticleProcessMaterial
	if particle_material != null:
		particle_material.emission_box_extents = Vector3(screen_size.x * 0.5, 25.0, 1.0)


# Carrega a lista de alas já concluídas no arquivo de progresso
func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		var saved_list = config.get_value("progresso", "desbloqueadas", [])
		completed_vaccines.assign(saved_list)
	else:
		completed_vaccines = []


# Retorna o estado da ala ("completed", "available" ou "locked") com base no desbloqueio sequencial
func _get_wing_state(index: int) -> String:
	var wing_id: String = MAP_WINGS[index]["id"]
	if completed_vaccines.has(wing_id):
		return "completed"
	if index == 0 or completed_vaccines.has(MAP_WINGS[index - 1]["id"]):
		return "available"
	return "locked"


# Desenha trilhas, auras, nós clicáveis e placas das alas proporcionalmente ao tamanho do canvas
func _draw_map() -> void:
	if pulse_tween != null and pulse_tween.is_valid():
		pulse_tween.kill()

	for child in nodes_canvas.get_children():
		child.queue_free()

	var canvas_size := nodes_canvas.size
	if canvas_size.x <= 0.0 or canvas_size.y <= 0.0:
		return

	var node_radius := 44.0
	var centers: Array[Vector2] = []
	for wing_data in MAP_WINGS:
		centers.append(Vector2(canvas_size.x * wing_data["rel_pos"].x, canvas_size.y * wing_data["rel_pos"].y))

	# Desenha as trilhas tracejadas conectando as alas em sequência
	for i in range(centers.size() - 1):
		var next_state := _get_wing_state(i + 1)
		var trail_color := Color(0.85, 0.90, 0.95, 0.55)
		if next_state == "completed":
			trail_color = Color("#00E676")
		elif next_state == "available":
			trail_color = Color("#4FC3F7")

		_create_dashed_line(centers[i], centers[i + 1], trail_color)

	var completed_count := 0
	var stage_buttons: Array[Button] = []
	var initial_focus_button: Button = null

	for i in range(MAP_WINGS.size()):
		var wing_data: Dictionary = MAP_WINGS[i]
		var state := _get_wing_state(i)
		if state == "completed":
			completed_count += 1
		var center := centers[i]

		# Aura pulsante para destacar a próxima ala disponível
		if state == "available":
			var aura_radius := node_radius + 14.0
			var aura := Panel.new()
			aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aura.size = Vector2(aura_radius * 2.0, aura_radius * 2.0)
			aura.position = center - Vector2(aura_radius, aura_radius)
			aura.pivot_offset = Vector2(aura_radius, aura_radius)

			var aura_style := StyleBoxFlat.new()
			aura_style.set_corner_radius_all(int(aura_radius))
			aura_style.bg_color = Color(0.129, 0.588, 0.953, 0.25)
			aura_style.border_width_left = 3
			aura_style.border_width_top = 3
			aura_style.border_width_right = 3
			aura_style.border_width_bottom = 3
			aura_style.border_color = Color(0.506, 0.831, 0.980, 0.9)
			aura.add_theme_stylebox_override("panel", aura_style)
			nodes_canvas.add_child(aura)

			pulse_tween = create_tween().set_loops()
			pulse_tween.tween_property(aura, "scale", Vector2(1.16, 1.16), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			pulse_tween.tween_property(aura, "scale", Vector2(0.98, 0.98), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(node_radius * 2.0, node_radius * 2.0)
		btn.size = Vector2(node_radius * 2.0, node_radius * 2.0)
		btn.position = center - Vector2(node_radius, node_radius)
		btn.pivot_offset = Vector2(node_radius, node_radius)
		btn.focus_mode = Control.FOCUS_ALL

		var circle_style := StyleBoxFlat.new()
		circle_style.set_corner_radius_all(int(node_radius))
		circle_style.border_width_left = 4
		circle_style.border_width_top = 4
		circle_style.border_width_right = 4
		circle_style.border_width_bottom = 7
		circle_style.shadow_color = Color(0.04, 0.08, 0.16, 0.45)
		circle_style.shadow_size = 12
		circle_style.shadow_offset = Vector2(0, 5)

		var icon_rect := TextureRect.new()
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_margin := 16.0
		icon_rect.position = Vector2(icon_margin, icon_margin - 2.0)
		icon_rect.size = Vector2(node_radius * 2.0 - icon_margin * 2.0, node_radius * 2.0 - icon_margin * 2.0)

		if state == "completed":
			icon_rect.texture = TEX_COMPLETED
			circle_style.bg_color = Color(0.94, 0.99, 0.96, 0.96)
			circle_style.border_color = Color("#00E676")

			var hover_style := circle_style.duplicate()
			hover_style.bg_color = Color(0.84, 0.98, 0.90, 1.0)
			var focus_style := hover_style.duplicate()
			focus_style.border_color = Color("#00B0FF")
			focus_style.border_width_left = 5
			focus_style.border_width_top = 5
			focus_style.border_width_right = 5
			focus_style.border_width_bottom = 8

			btn.add_theme_stylebox_override("normal", circle_style)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_stylebox_override("pressed", hover_style)
			btn.add_theme_stylebox_override("focus", focus_style)
			btn.pressed.connect(_start_briefing_transition.bind(i))
			_connect_hover_zoom(btn)
			stage_buttons.append(btn)
			if initial_focus_button == null:
				initial_focus_button = btn

		elif state == "available":
			icon_rect.texture = TEX_CURRENT
			circle_style.bg_color = Color("#1976D2")
			circle_style.border_color = Color("#81D4FA")

			var hover_style := circle_style.duplicate()
			hover_style.bg_color = Color("#2196F3")
			var focus_style := hover_style.duplicate()
			focus_style.border_color = Color("#00E676")
			focus_style.border_width_left = 5
			focus_style.border_width_top = 5
			focus_style.border_width_right = 5
			focus_style.border_width_bottom = 8

			btn.add_theme_stylebox_override("normal", circle_style)
			btn.add_theme_stylebox_override("hover", hover_style)
			btn.add_theme_stylebox_override("pressed", hover_style)
			btn.add_theme_stylebox_override("focus", focus_style)
			btn.pressed.connect(_start_briefing_transition.bind(i))
			_connect_hover_zoom(btn)
			stage_buttons.append(btn)
			initial_focus_button = btn

		else:
			icon_rect.texture = TEX_LOCKED
			btn.disabled = true
			btn.focus_mode = Control.FOCUS_NONE

			circle_style.bg_color = Color(0.15, 0.20, 0.26, 0.90)
			circle_style.border_color = Color("#607D8B")
			btn.add_theme_stylebox_override("disabled", circle_style)

		btn.add_child(icon_rect)
		nodes_canvas.add_child(btn)

		# Monta a placa descritiva exibida abaixo de cada nó da ala
		var is_unlocked := (state != "locked")
		var tag_panel := PanelContainer.new()
		var tag_style := StyleBoxFlat.new()
		tag_style.bg_color = Color(1, 1, 1, 0.96) if is_unlocked else Color(0.15, 0.20, 0.26, 0.92)
		tag_style.border_width_left = 6
		tag_style.border_width_top = 2
		tag_style.border_width_right = 2
		tag_style.border_width_bottom = 4
		tag_style.border_color = wing_data["color"] if is_unlocked else Color("#607D8B")
		tag_style.set_corner_radius_all(10)
		tag_style.content_margin_left = 12
		tag_style.content_margin_top = 6
		tag_style.content_margin_right = 14
		tag_style.content_margin_bottom = 6
		tag_style.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		tag_style.shadow_size = 10
		tag_style.shadow_offset = Vector2(0, 4)
		tag_panel.add_theme_stylebox_override("panel", tag_style)

		var tag_vbox := VBoxContainer.new()
		tag_vbox.add_theme_constant_override("separation", 1)
		tag_panel.add_child(tag_vbox)

		var phase_label := Label.new()
		phase_label.text = "FASE " + wing_data["number"] + " • " + wing_data["floor"]
		phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		phase_label.add_theme_font_size_override("font_size", 10)
		phase_label.add_theme_color_override("font_color", Color("#546E7A") if is_unlocked else Color("#90A4AE"))
		tag_vbox.add_child(phase_label)

		var name_label := Label.new()
		name_label.text = wing_data["name"]
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", Color("#1C262E") if is_unlocked else Color("#ECEFF1"))
		tag_vbox.add_child(name_label)

		var subtitle_label := Label.new()
		subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle_label.add_theme_font_size_override("font_size", 12)
		if state == "locked":
			subtitle_label.text = "Bloqueado"
			subtitle_label.add_theme_color_override("font_color", Color("#90A4AE"))
		elif state == "completed":
			subtitle_label.text = "✓ " + wing_data["vaccine"]
			subtitle_label.add_theme_color_override("font_color", Color("#008947"))
		else:
			subtitle_label.text = "▶ " + wing_data["vaccine"]
			subtitle_label.add_theme_color_override("font_color", Color("#1976D2"))
		tag_vbox.add_child(subtitle_label)

		nodes_canvas.add_child(tag_panel)
		tag_panel.reset_size()
		tag_panel.position = Vector2(center.x - tag_panel.size.x * 0.5, center.y + node_radius + 10.0)

	# Atualiza a legenda superior com a contagem real de alas concluídas
	_update_top_legend(completed_count)

	# Conecta a navegação por setas entre as alas desbloqueadas e o botão Voltar
	var back_btn: Button = %BackButton
	if stage_buttons.size() > 0:
		back_btn.focus_neighbor_bottom = stage_buttons[0].get_path()
		for idx in range(stage_buttons.size()):
			var stage_btn := stage_buttons[idx]
			stage_btn.focus_neighbor_top = back_btn.get_path()
			if idx > 0:
				stage_btn.focus_neighbor_left = stage_buttons[idx - 1].get_path()
			if idx < stage_buttons.size() - 1:
				stage_btn.focus_neighbor_right = stage_buttons[idx + 1].get_path()

	if initial_focus_button != null:
		initial_focus_button.grab_focus()


# Reconstrói a legenda superior com os ícones oficiais e a contagem real de alas concluídas
func _update_top_legend(completed_count: int) -> void:
	var parent_legend := legend_label.get_parent()
	legend_label.visible = false

	# Remove imediatamente a legenda anterior antes de recriar, evitando colisão de nomes no mesmo frame
	var previous_legend := parent_legend.get_node_or_null("CustomLegendHBox")
	if previous_legend != null:
		parent_legend.remove_child(previous_legend)
		previous_legend.queue_free()

	var hbox := HBoxContainer.new()
	hbox.name = "CustomLegendHBox"
	hbox.add_theme_constant_override("separation", 10)
	parent_legend.add_child(hbox)

	var legend_items := [
		{"tex": TEX_COMPLETED, "text": "Concluída (%d/%d)" % [completed_count, MAP_WINGS.size()]},
		{"tex": TEX_CURRENT, "text": "Atual"},
		{"tex": TEX_LOCKED, "text": "Bloqueada"}
	]

	for idx in range(legend_items.size()):
		var item: Dictionary = legend_items[idx]
		var icon := TextureRect.new()
		icon.texture = item["tex"]
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon)

		var label := Label.new()
		label.text = item["text"]
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Color("#1C262E"))
		hbox.add_child(label)

		if idx < legend_items.size() - 1:
			var separator := Label.new()
			separator.text = "•"
			separator.add_theme_font_size_override("font_size", 14)
			separator.add_theme_color_override("font_color", Color("#78909C"))
			hbox.add_child(separator)


# Aplica animação suave de zoom quando o botão recebe hover ou foco
func _connect_hover_zoom(btn: Button) -> void:
	var scale_up := func() -> void:
		var tween := create_tween()
		tween.tween_property(btn, "scale", Vector2(1.10, 1.10), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var scale_reset := func() -> void:
		if not btn.has_focus() and not btn.is_hovered():
			var tween := create_tween()
			tween.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE)

	btn.mouse_entered.connect(scale_up)
	btn.mouse_exited.connect(scale_reset)
	btn.focus_entered.connect(scale_up)
	btn.focus_exited.connect(scale_reset)


# Desenha uma linha tracejada com sombra ligando duas alas no mapa
func _create_dashed_line(start_pos: Vector2, end_pos: Vector2, color: Color) -> void:
	var distance := start_pos.distance_to(end_pos)
	var direction := (end_pos - start_pos).normalized()
	var dash_length := 11.0
	var gap_length := 9.0
	var step := dash_length + gap_length
	var current_dist := 0.0

	while current_dist < distance:
		var p1 := start_pos + direction * current_dist
		var p2 := start_pos + direction * minf(current_dist + dash_length, distance)

		var shadow := Line2D.new()
		shadow.add_point(p1 + Vector2(0, 2))
		shadow.add_point(p2 + Vector2(0, 2))
		shadow.width = 5.0
		shadow.begin_cap_mode = Line2D.LINE_CAP_ROUND
		shadow.end_cap_mode = Line2D.LINE_CAP_ROUND
		shadow.default_color = Color(0.0, 0.0, 0.0, 0.35)
		nodes_canvas.add_child(shadow)

		var segment := Line2D.new()
		segment.add_point(p1)
		segment.add_point(p2)
		segment.width = 4.0
		segment.begin_cap_mode = Line2D.LINE_CAP_ROUND
		segment.end_cap_mode = Line2D.LINE_CAP_ROUND
		segment.default_color = color
		nodes_canvas.add_child(segment)
		current_dist += step


# Grava a ala selecionada na sessão, exibe a barra de carregamento e abre o Briefing
func _start_briefing_transition(index: int) -> void:
	if is_loading_briefing:
		return
	is_loading_briefing = true

	var wing_data: Dictionary = MAP_WINGS[index]

	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("sessao", "ala_selecionada", wing_data["id"])
	config.save(SAVE_PATH)

	loading_title_label.text = "INFILTRANDO EM: %s..." % wing_data["name"].to_upper()
	loading_progress_bar.value = 0.0
	loading_overlay.visible = true

	var tween := create_tween()
	tween.tween_property(loading_progress_bar, "value", 100.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished

	if ResourceLoader.exists(SCENE_BRIEFING):
		get_tree().change_scene_to_file(SCENE_BRIEFING)
	else:
		loading_overlay.visible = false
		is_loading_briefing = false
		push_warning("Cena de Briefing ainda não criada: " + SCENE_BRIEFING)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
