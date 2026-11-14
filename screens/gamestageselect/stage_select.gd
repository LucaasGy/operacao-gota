extends Control

const SCENE_MAIN_MENU := "res://scenes/ui/main_menu.tscn"
const SCENE_BRIEFING := "res://scenes/ui/stage_briefing.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

# Ajuste pos_rel (x, y entre 0.0 e 1.0) caso queira alinhar algum medalhão exatamente no centro de cada sala da sua imagem
const ALAS_MAPA := [
	{
		"id": "bcg",
		"numero": "01",
		"andar": "1º ANDAR",
		"nome": "Recepção",
		"vacina": "Tuberculose",
		"cor": Color("#EC407A"), # Rosa
		"pos_rel": Vector2(0.13, 0.65)
	},
	{
		"id": "febre_amarela",
		"numero": "02",
		"andar": "2º ANDAR",
		"nome": "Pediatria",
		"vacina": "Febre Amarela",
		"cor": Color("#FFCA28"), # Amarelo
		"pos_rel": Vector2(0.32, 0.36)
	},
	{
		"id": "hepatite_b",
		"numero": "03",
		"andar": "3º ANDAR",
		"nome": "Bloco Operatório",
		"vacina": "Hepatite B",
		"cor": Color("#E53935"), # Vermelho
		"pos_rel": Vector2(0.51, 0.60)
	},
	{
		"id": "triplice_viral",
		"numero": "04",
		"andar": "4º ANDAR",
		"nome": "Laboratório",
		"vacina": "Tríplice Viral",
		"cor": Color("#2196F3"), # Azul
		"pos_rel": Vector2(0.70, 0.34)
	},
	{
		"id": "covid19",
		"numero": "05",
		"andar": "5º ANDAR",
		"nome": "UTI Central",
		"vacina": "COVID-19",
		"cor": Color("#43A047"), # Verde
		"pos_rel": Vector2(0.87, 0.54)
	}
]

@onready var nodes_canvas: Control = %NodesCanvas
@onready var smoke_particles: GPUParticles2D = $PurpleSmokeParticles
@onready var legend_label: Label = %LegendLabel
@onready var loading_overlay: ColorRect = %LoadingOverlay
@onready var loading_title_label: Label = %LoadingTitleLabel
@onready var loading_progress_bar: ProgressBar = %LoadingProgressBar

var vacinas_concluidas: Array[String] = []
var carregando_briefing: bool = false
var pulse_tween: Tween

func _ready() -> void:
	get_tree().paused = false
	%BackButton.pressed.connect(_on_back_pressed)
	
	_carregar_progresso()
	_ajustar_particulas()
	get_viewport().size_changed.connect(_ajustar_particulas)
	
	await get_tree().process_frame
	_desenhar_mapa()
	nodes_canvas.resized.connect(_desenhar_mapa)

func _ajustar_particulas() -> void:
	var tamanho_tela := get_viewport_rect().size
	smoke_particles.position = Vector2(tamanho_tela.x * 0.5, tamanho_tela.y)
	var mat := smoke_particles.process_material as ParticleProcessMaterial
	if mat:
		mat.emission_box_extents = Vector3(tamanho_tela.x * 0.5, 25.0, 1.0)

func _carregar_progresso() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		var salvas = config.get_value("progresso", "desbloqueadas", [])
		vacinas_concluidas.assign(salvas)
	else:
		vacinas_concluidas = []

func _obter_estado_ala(indice: int) -> String:
	var id_ala: String = ALAS_MAPA[indice]["id"]
	if vacinas_concluidas.has(id_ala):
		return "concluida"
	if indice == 0 or vacinas_concluidas.has(ALAS_MAPA[indice - 1]["id"]):
		return "disponivel"
	return "bloqueada"

func _desenhar_mapa() -> void:
	if pulse_tween and pulse_tween.is_valid():
		pulse_tween.kill()
	
	for child in nodes_canvas.get_children():
		child.queue_free()
	
	var area := nodes_canvas.size
	if area.x <= 0 or area.y <= 0:
		return
	
	var raio_no := 54.0 # Medalhões grandes (108x108 px)
	var centros: Array[Vector2] = []
	for dados in ALAS_MAPA:
		centros.append(Vector2(area.x * dados["pos_rel"].x, area.y * dados["pos_rel"].y))
	
	# 1. Linhas tracejadas conectando os medalhões sobre a planta baixa desfocada
	for i in range(centros.size() - 1):
		var estado_prox := _obter_estado_ala(i + 1)
		var cor_trilha := Color("#78909C")
		if estado_prox == "concluida":
			cor_trilha = Color("#00C853")
		elif estado_prox == "disponivel":
			cor_trilha = Color("#1976D2")
		
		_criar_linha_tracejada(centros[i], centros[i + 1], cor_trilha)
	
	# 2. Medalhões de seleção de fase
	var total_concluidas := 0
	for i in range(ALAS_MAPA.size()):
		var dados: Dictionary = ALAS_MAPA[i]
		var estado := _obter_estado_ala(i)
		if estado == "concluida":
			total_concluidas += 1
		var centro := centros[i]
		
		# Aura pulsante externa na fase atual
		if estado == "disponivel":
			var raio_aura := raio_no + 16.0
			var aura := Panel.new()
			aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aura.size = Vector2(raio_aura * 2.0, raio_aura * 2.0)
			aura.position = centro - Vector2(raio_aura, raio_aura)
			aura.pivot_offset = Vector2(raio_aura, raio_aura)
			
			var style_aura := StyleBoxFlat.new()
			style_aura.set_corner_radius_all(int(raio_aura))
			style_aura.bg_color = Color(0.129, 0.588, 0.953, 0.22)
			style_aura.border_width_left = 4
			style_aura.border_width_top = 4
			style_aura.border_width_right = 4
			style_aura.border_width_bottom = 4
			style_aura.border_color = Color(0.129, 0.588, 0.953, 0.72)
			aura.add_theme_stylebox_override("panel", style_aura)
			nodes_canvas.add_child(aura)
			
			pulse_tween = create_tween().set_loops()
			pulse_tween.tween_property(aura, "scale", Vector2(1.15, 1.15), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			pulse_tween.tween_property(aura, "scale", Vector2(0.98, 0.98), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		
		# Anel decorativo externo do medalhão
		var raio_anel := raio_no + 6.0
		var anel := Panel.new()
		anel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		anel.size = Vector2(raio_anel * 2.0, raio_anel * 2.0)
		anel.position = centro - Vector2(raio_anel, raio_anel)
		var style_anel := StyleBoxFlat.new()
		style_anel.set_corner_radius_all(int(raio_anel))
		style_anel.bg_color = Color(1, 1, 1, 0.95)
		style_anel.border_width_left = 3
		style_anel.border_width_top = 3
		style_anel.border_width_right = 3
		style_anel.border_width_bottom = 3
		if estado == "concluida":
			style_anel.border_color = Color("#00E676")
		elif estado == "disponivel":
			style_anel.border_color = Color("#81D4FA")
		else:
			style_anel.border_color = Color("#B0BEC5")
		anel.add_theme_stylebox_override("panel", style_anel)
		nodes_canvas.add_child(anel)
		
		# Botão circular principal (108x108)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(raio_no * 2.0, raio_no * 2.0)
		btn.size = Vector2(raio_no * 2.0, raio_no * 2.0)
		btn.position = centro - Vector2(raio_no, raio_no)
		btn.pivot_offset = Vector2(raio_no, raio_no)
		btn.add_theme_font_size_override("font_size", 44)
		
		var style_circ := StyleBoxFlat.new()
		style_circ.set_corner_radius_all(int(raio_no))
		style_circ.border_width_left = 5
		style_circ.border_width_top = 5
		style_circ.border_width_right = 5
		style_circ.border_width_bottom = 9
		style_circ.shadow_color = Color(0, 0, 0, 0.24)
		style_circ.shadow_size = 9
		style_circ.shadow_offset = Vector2(0, 4)
		
		if estado == "concluida":
			btn.text = "🛡️"
			btn.add_theme_color_override("font_color", Color("#1976D2"))
			btn.add_theme_color_override("font_hover_color", Color("#1976D2"))
			btn.add_theme_color_override("font_focus_color", Color("#1976D2"))
			btn.add_theme_color_override("font_pressed_color", Color("#1976D2"))
			
			style_circ.bg_color = Color(1, 1, 1, 1)
			style_circ.border_color = Color("#00C853")
			
			var style_hov := style_circ.duplicate()
			style_hov.bg_color = Color(0.92, 1.0, 0.95, 1)
			btn.add_theme_stylebox_override("normal", style_circ)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("focus", style_hov)
			btn.add_theme_stylebox_override("pressed", style_hov)
			btn.pressed.connect(_iniciar_transicao_briefing.bind(i))
			_conectar_zoom_hover(btn)
			
		elif estado == "disponivel":
			btn.text = "💉"
			btn.add_theme_color_override("font_color", Color(1, 1, 1, 1))
			btn.add_theme_color_override("font_hover_color", Color(1, 1, 1, 1))
			btn.add_theme_color_override("font_focus_color", Color(1, 1, 1, 1))
			btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 1))
			
			style_circ.bg_color = Color("#1976D2")
			style_circ.border_color = Color("#0D47A1")
			
			var style_hov := style_circ.duplicate()
			style_hov.bg_color = Color("#2196F3")
			btn.add_theme_stylebox_override("normal", style_circ)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("focus", style_hov)
			btn.add_theme_stylebox_override("pressed", style_hov)
			btn.pressed.connect(_iniciar_transicao_briefing.bind(i))
			_conectar_zoom_hover(btn)
			
		else:
			btn.text = "🔒"
			btn.disabled = true
			btn.add_theme_color_override("font_disabled_color", Color("#546E7A"))
			
			style_circ.bg_color = Color("#ECEFF1")
			style_circ.border_color = Color("#90A4AE")
			btn.add_theme_stylebox_override("disabled", style_circ)
		
		nodes_canvas.add_child(btn)
		
		# Badge numérico no topo do medalhão ("FASE 01"..."FASE 05")
		var num_badge := PanelContainer.new()
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var style_num := StyleBoxFlat.new()
		style_num.set_corner_radius_all(12)
		style_num.content_margin_left = 9
		style_num.content_margin_right = 9
		style_num.content_margin_top = 2
		style_num.content_margin_bottom = 2
		style_num.border_width_left = 2
		style_num.border_width_top = 2
		style_num.border_width_right = 2
		style_num.border_width_bottom = 2
		style_num.border_color = Color(1, 1, 1, 1)
		style_num.bg_color = dados["cor"] if estado != "bloqueada" else Color("#607D8B")
		num_badge.add_theme_stylebox_override("panel", style_num)
		
		var lbl_num := Label.new()
		lbl_num.text = "FASE " + dados["numero"]
		lbl_num.add_theme_font_size_override("font_size", 11)
		lbl_num.add_theme_color_override("font_color", Color(1, 1, 1, 1) if dados["id"] != "febre_amarela" or estado == "bloqueada" else Color("#222222"))
		num_badge.add_child(lbl_num)
		nodes_canvas.add_child(num_badge)
		num_badge.reset_size()
		num_badge.position = Vector2(centro.x - num_badge.size.x * 0.5, centro.y - raio_no - 14.0)
		
		# Etiqueta detalhada abaixo do medalhão
		var tag_panel := PanelContainer.new()
		var style_tag := StyleBoxFlat.new()
		style_tag.bg_color = Color(1, 1, 1, 0.98)
		style_tag.border_width_left = 7
		style_tag.border_width_top = 2
		style_tag.border_width_right = 2
		style_tag.border_width_bottom = 4
		style_tag.border_color = dados["cor"] if estado != "bloqueada" else Color("#90A4AE")
		style_tag.set_corner_radius_all(10)
		style_tag.content_margin_left = 12
		style_tag.content_margin_top = 6
		style_tag.content_margin_right = 14
		style_tag.content_margin_bottom = 6
		style_tag.shadow_color = Color(0, 0, 0, 0.16)
		style_tag.shadow_size = 6
		style_tag.shadow_offset = Vector2(0, 3)
		tag_panel.add_theme_stylebox_override("panel", style_tag)
		
		var tag_vbox := VBoxContainer.new()
		tag_vbox.add_theme_constant_override("separation", 2)
		tag_panel.add_child(tag_vbox)
		
		var lbl_nome := Label.new()
		lbl_nome.text = dados["nome"]
		lbl_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_nome.add_theme_font_size_override("font_size", 16)
		lbl_nome.add_theme_color_override("font_color", Color("#1C262E"))
		tag_vbox.add_child(lbl_nome)
		
		var lbl_sub := Label.new()
		lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_sub.add_theme_font_size_override("font_size", 13)
		if estado == "bloqueada":
			lbl_sub.text = dados["andar"] + " • Bloqueado"
			lbl_sub.add_theme_color_override("font_color", Color("#78909C"))
		elif estado == "concluida":
			lbl_sub.text = "✓ " + dados["vacina"]
			lbl_sub.add_theme_color_override("font_color", Color("#008947"))
		else:
			lbl_sub.text = "▶ " + dados["vacina"]
			lbl_sub.add_theme_color_override("font_color", Color("#1976D2"))
		tag_vbox.add_child(lbl_sub)
		
		nodes_canvas.add_child(tag_panel)
		tag_panel.reset_size()
		tag_panel.position = Vector2(centro.x - tag_panel.size.x * 0.5, centro.y + raio_no + 14.0)
	
	legend_label.text = "🛡️ Concluída (%d/%d)   •   💉 Atual   •   🔒 Bloqueada" % [total_concluidas, ALAS_MAPA.size()]

func _conectar_zoom_hover(btn: Button) -> void:
	btn.mouse_entered.connect(func():
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func():
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_SINE)
	)

func _criar_linha_tracejada(inicio: Vector2, fim: Vector2, cor: Color) -> void:
	var distancia := inicio.distance_to(fim)
	var direcao := (fim - inicio).normalized()
	var tamanho_traco := 13.0
	var espaco := 10.0
	var passo := tamanho_traco + espaco
	var atual := 0.0
	
	while atual < distancia:
		var p1 := inicio + direcao * atual
		var p2 := inicio + direcao * minf(atual + tamanho_traco, distancia)
		
		var sombra := Line2D.new()
		sombra.add_point(p1 + Vector2(0, 3))
		sombra.add_point(p2 + Vector2(0, 3))
		sombra.width = 6.5
		sombra.begin_cap_mode = Line2D.LINE_CAP_ROUND
		sombra.end_cap_mode = Line2D.LINE_CAP_ROUND
		sombra.default_color = Color(0, 0, 0, 0.18)
		nodes_canvas.add_child(sombra)
		
		var seg := Line2D.new()
		seg.add_point(p1)
		seg.add_point(p2)
		seg.width = 5.5
		seg.begin_cap_mode = Line2D.LINE_CAP_ROUND
		seg.end_cap_mode = Line2D.LINE_CAP_ROUND
		seg.default_color = cor
		nodes_canvas.add_child(seg)
		atual += passo

func _iniciar_transicao_briefing(indice: int) -> void:
	if carregando_briefing:
		return
	carregando_briefing = true
	
	var dados: Dictionary = ALAS_MAPA[indice]
	
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	config.set_value("sessao", "ala_selecionada", dados["id"])
	config.save(SAVE_PATH)
	
	loading_title_label.text = "INFILTRANDO EM: %s..." % dados["nome"].to_upper()
	loading_progress_bar.value = 0.0
	loading_overlay.visible = true
	
	var tween := create_tween()
	tween.tween_property(loading_progress_bar, "value", 100.0, 1.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tween.finished
	
	if ResourceLoader.exists(SCENE_BRIEFING):
		get_tree().change_scene_to_file(SCENE_BRIEFING)
	else:
		loading_overlay.visible = false
		carregando_briefing = false
		push_warning("Cena de Briefing ainda não criada: " + SCENE_BRIEFING)

func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(SCENE_MAIN_MENU)
