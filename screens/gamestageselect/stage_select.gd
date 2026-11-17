extends Control

const SCENE_MAIN_MENU := "res://screens/gamemenu/main_menu.tscn"
const SCENE_BRIEFING := "res://screens/gamestagebriefing/stage_briefing.tscn"
const SAVE_PATH := "user://caderneta_gota.cfg"

const TEX_CONCLUIDA: Texture2D = preload("res://sprites/gamemenu/completed.png")
const TEX_ATUAL: Texture2D = preload("res://sprites/gamemenu/syringe2.png")
const TEX_BLOQUEADA: Texture2D = preload("res://sprites/gamemenu/locked.png")

const ALAS_MAPA := [
	{
		"id": "bcg",
		"numero": "01",
		"andar": "1º ANDAR",
		"nome": "Recepção",
		"vacina": "Tuberculose",
		"cor": Color("#EC407A"), # Rosa
		"pos_rel": Vector2(0.14, 0.66)
	},
	{
		"id": "febre_amarela",
		"numero": "02",
		"andar": "2º ANDAR",
		"nome": "Pediatria",
		"vacina": "Febre Amarela",
		"cor": Color("#FFCA28"), # Amarelo
		"pos_rel": Vector2(0.32, 0.42)
	},
	{
		"id": "hepatite_b",
		"numero": "03",
		"andar": "3º ANDAR",
		"nome": "Bloco Operatório",
		"vacina": "Hepatite B",
		"cor": Color("#E53935"), # Vermelho
		"pos_rel": Vector2(0.50, 0.62)
	},
	{
		"id": "triplice_viral",
		"numero": "04",
		"andar": "4º ANDAR",
		"nome": "Laboratório",
		"vacina": "Tríplice Viral",
		"cor": Color("#2196F3"), # Azul
		"pos_rel": Vector2(0.68, 0.38)
	},
	{
		"id": "covid19",
		"numero": "05",
		"andar": "5º ANDAR",
		"nome": "UTI Central",
		"vacina": "COVID-19",
		"cor": Color("#43A047"), # Verde
		"pos_rel": Vector2(0.86, 0.56)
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
	
	var raio_no := 44.0
	var centros: Array[Vector2] = []
	for dados in ALAS_MAPA:
		centros.append(Vector2(area.x * dados["pos_rel"].x, area.y * dados["pos_rel"].y))
	
	for i in range(centros.size() - 1):
		var estado_prox := _obter_estado_ala(i + 1)
		var cor_trilha := Color(0.85, 0.90, 0.95, 0.55)
		if estado_prox == "concluida":
			cor_trilha = Color("#00E676")
		elif estado_prox == "disponivel":
			cor_trilha = Color("#4FC3F7")
		
		_criar_linha_tracejada(centros[i], centros[i + 1], cor_trilha)
	
	var total_concluidas := 0
	var botoes_fases: Array[Button] = []
	var btn_foco_inicial: Button = null
	
	for i in range(ALAS_MAPA.size()):
		var dados: Dictionary = ALAS_MAPA[i]
		var estado := _obter_estado_ala(i)
		if estado == "concluida":
			total_concluidas += 1
		var centro := centros[i]
		
		if estado == "disponivel":
			var raio_aura := raio_no + 14.0
			var aura := Panel.new()
			aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aura.size = Vector2(raio_aura * 2.0, raio_aura * 2.0)
			aura.position = centro - Vector2(raio_aura, raio_aura)
			aura.pivot_offset = Vector2(raio_aura, raio_aura)
			
			var style_aura := StyleBoxFlat.new()
			style_aura.set_corner_radius_all(int(raio_aura))
			style_aura.bg_color = Color(0.129, 0.588, 0.953, 0.25)
			style_aura.border_width_left = 3
			style_aura.border_width_top = 3
			style_aura.border_width_right = 3
			style_aura.border_width_bottom = 3
			style_aura.border_color = Color(0.506, 0.831, 0.980, 0.9)
			aura.add_theme_stylebox_override("panel", style_aura)
			nodes_canvas.add_child(aura)
			
			pulse_tween = create_tween().set_loops()
			pulse_tween.tween_property(aura, "scale", Vector2(1.16, 1.16), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			pulse_tween.tween_property(aura, "scale", Vector2(0.98, 0.98), 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(raio_no * 2.0, raio_no * 2.0)
		btn.size = Vector2(raio_no * 2.0, raio_no * 2.0)
		btn.position = centro - Vector2(raio_no, raio_no)
		btn.pivot_offset = Vector2(raio_no, raio_no)
		btn.focus_mode = Control.FOCUS_ALL
		
		var style_circ := StyleBoxFlat.new()
		style_circ.set_corner_radius_all(int(raio_no))
		style_circ.border_width_left = 4
		style_circ.border_width_top = 4
		style_circ.border_width_right = 4
		style_circ.border_width_bottom = 7
		style_circ.shadow_color = Color(0.04, 0.08, 0.16, 0.45)
		style_circ.shadow_size = 12
		style_circ.shadow_offset = Vector2(0, 5)
		
		var icone_rect := TextureRect.new()
		icone_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icone_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icone_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var margem_icone := 16.0
		icone_rect.position = Vector2(margem_icone, margem_icone - 2.0)
		icone_rect.size = Vector2(raio_no * 2.0 - margem_icone * 2.0, raio_no * 2.0 - margem_icone * 2.0)
		
		if estado == "concluida":
			icone_rect.texture = TEX_CONCLUIDA
			style_circ.bg_color = Color(0.94, 0.99, 0.96, 0.96)
			style_circ.border_color = Color("#00E676")
			
			var style_hov := style_circ.duplicate()
			style_hov.bg_color = Color(0.84, 0.98, 0.90, 1.0)
			var style_foc := style_hov.duplicate()
			style_foc.border_color = Color("#00B0FF")
			style_foc.border_width_left = 5
			style_foc.border_width_top = 5
			style_foc.border_width_right = 5
			style_foc.border_width_bottom = 8
			
			btn.add_theme_stylebox_override("normal", style_circ)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("pressed", style_hov)
			btn.add_theme_stylebox_override("focus", style_foc)
			btn.pressed.connect(_iniciar_transicao_briefing.bind(i))
			_conectar_zoom_hover(btn)
			botoes_fases.append(btn)
			if btn_foco_inicial == null:
				btn_foco_inicial = btn
			
		elif estado == "disponivel":
			icone_rect.texture = TEX_ATUAL
			style_circ.bg_color = Color("#1976D2")
			style_circ.border_color = Color("#81D4FA")
			
			var style_hov := style_circ.duplicate()
			style_hov.bg_color = Color("#2196F3")
			var style_foc := style_hov.duplicate()
			style_foc.border_color = Color("#00E676")
			style_foc.border_width_left = 5
			style_foc.border_width_top = 5
			style_foc.border_width_right = 5
			style_foc.border_width_bottom = 8
			
			btn.add_theme_stylebox_override("normal", style_circ)
			btn.add_theme_stylebox_override("hover", style_hov)
			btn.add_theme_stylebox_override("pressed", style_hov)
			btn.add_theme_stylebox_override("focus", style_foc)
			btn.pressed.connect(_iniciar_transicao_briefing.bind(i))
			_conectar_zoom_hover(btn)
			botoes_fases.append(btn)
			btn_foco_inicial = btn
			
		else:
			icone_rect.texture = TEX_BLOQUEADA
			btn.disabled = true
			btn.focus_mode = Control.FOCUS_NONE
			
			style_circ.bg_color = Color(0.15, 0.20, 0.26, 0.90)
			style_circ.border_color = Color("#607D8B")
			btn.add_theme_stylebox_override("disabled", style_circ)
		
		btn.add_child(icone_rect)
		nodes_canvas.add_child(btn)
		
		var tag_panel := PanelContainer.new()
		var style_tag := StyleBoxFlat.new()
		style_tag.bg_color = Color(1, 1, 1, 0.96) if estado != "bloqueada" else Color(0.15, 0.20, 0.26, 0.92)
		style_tag.border_width_left = 6
		style_tag.border_width_top = 2
		style_tag.border_width_right = 2
		style_tag.border_width_bottom = 4
		style_tag.border_color = dados["cor"] if estado != "bloqueada" else Color("#607D8B")
		style_tag.set_corner_radius_all(10)
		style_tag.content_margin_left = 12
		style_tag.content_margin_top = 6
		style_tag.content_margin_right = 14
		style_tag.content_margin_bottom = 6
		style_tag.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
		style_tag.shadow_size = 10
		style_tag.shadow_offset = Vector2(0, 4)
		tag_panel.add_theme_stylebox_override("panel", style_tag)
		
		var tag_vbox := VBoxContainer.new()
		tag_vbox.add_theme_constant_override("separation", 1)
		tag_panel.add_child(tag_vbox)
		
		var lbl_fase := Label.new()
		lbl_fase.text = "FASE " + dados["numero"] + " • " + dados["andar"]
		lbl_fase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_fase.add_theme_font_size_override("font_size", 10)
		lbl_fase.add_theme_color_override("font_color", Color("#546E7A") if estado != "bloqueada" else Color("#90A4AE"))
		tag_vbox.add_child(lbl_fase)
		
		var lbl_nome := Label.new()
		lbl_nome.text = dados["nome"]
		lbl_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_nome.add_theme_font_size_override("font_size", 15)
		lbl_nome.add_theme_color_override("font_color", Color("#1C262E") if estado != "bloqueada" else Color("#ECEFF1"))
		tag_vbox.add_child(lbl_nome)
		
		var lbl_sub := Label.new()
		lbl_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl_sub.add_theme_font_size_override("font_size", 12)
		if estado == "bloqueada":
			lbl_sub.text = "Bloqueado"
			lbl_sub.add_theme_color_override("font_color", Color("#90A4AE"))
		elif estado == "concluida":
			lbl_sub.text = "✓ " + dados["vacina"]
			lbl_sub.add_theme_color_override("font_color", Color("#008947"))
		else:
			lbl_sub.text = "▶ " + dados["vacina"]
			lbl_sub.add_theme_color_override("font_color", Color("#1976D2"))
		tag_vbox.add_child(lbl_sub)
		
		nodes_canvas.add_child(tag_panel)
		tag_panel.reset_size()
		tag_panel.position = Vector2(centro.x - tag_panel.size.x * 0.5, centro.y + raio_no + 10.0)
	
	# Amarra a navegação por setas entre as fases desbloqueadas e o botão VOLTAR no cabeçalho
	var back_btn: Button = %BackButton
	if botoes_fases.size() > 0:
		back_btn.focus_neighbor_bottom = botoes_fases[0].get_path()
		for idx in range(botoes_fases.size()):
			var b := botoes_fases[idx]
			b.focus_neighbor_top = back_btn.get_path()
			if idx > 0:
				b.focus_neighbor_left = botoes_fases[idx - 1].get_path()
			if idx < botoes_fases.size() - 1:
				b.focus_neighbor_right = botoes_fases[idx + 1].get_path()
	
	if btn_foco_inicial != null:
		btn_foco_inicial.grab_focus()

func _atualizar_legenda_superior(total_concluidas: int) -> void:
	var parent_legend := legend_label.get_parent()
	legend_label.visible = false
	
	# Evita duplicar a legenda customizada ao redimensionar a janela
	var antiga := parent_legend.get_node_or_null("CustomLegendHBox")
	if antiga:
		antiga.queue_free()
	
	var hbox := HBoxContainer.new()
	hbox.name = "CustomLegendHBox"
	hbox.add_theme_constant_override("separation", 10)
	parent_legend.add_child(hbox)
	
	var itens := [
		{"tex": TEX_CONCLUIDA, "texto": "Concluída (%d/%d)" % [total_concluidas, ALAS_MAPA.size()]},
		{"tex": TEX_ATUAL, "texto": "Atual"},
		{"tex": TEX_BLOQUEADA, "texto": "Bloqueada"}
	]
	
	for idx in range(itens.size()):
		var item: Dictionary = itens[idx]
		var icon := TextureRect.new()
		icon.texture = item["tex"]
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		hbox.add_child(icon)
		
		var lbl := Label.new()
		lbl.text = item["texto"]
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color("#1C262E"))
		hbox.add_child(lbl)
		
		if idx < itens.size() - 1:
			var sep := Label.new()
			sep.text = "•"
			sep.add_theme_font_size_override("font_size", 14)
			sep.add_theme_color_override("font_color", Color("#78909C"))
			hbox.add_child(sep)

func _conectar_zoom_hover(btn: Button) -> void:
	var ampliar := func():
		var tw := create_tween()
		tw.tween_property(btn, "scale", Vector2(1.10, 1.10), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var restaurar := func():
		if not btn.has_focus() and not btn.is_hovered():
			var tw := create_tween()
			tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.14).set_trans(Tween.TRANS_SINE)
	
	btn.mouse_entered.connect(ampliar)
	btn.mouse_exited.connect(restaurar)
	btn.focus_entered.connect(ampliar)
	btn.focus_exited.connect(restaurar)

func _criar_linha_tracejada(inicio: Vector2, fim: Vector2, cor: Color) -> void:
	var distancia := inicio.distance_to(fim)
	var direcao := (fim - inicio).normalized()
	var tamanho_traco := 11.0
	var espaco := 9.0
	var passo := tamanho_traco + espaco
	var atual := 0.0
	
	while atual < distancia:
		var p1 := inicio + direcao * atual
		var p2 := inicio + direcao * minf(atual + tamanho_traco, distancia)
		
		var sombra := Line2D.new()
		sombra.add_point(p1 + Vector2(0, 2))
		sombra.add_point(p2 + Vector2(0, 2))
		sombra.width = 5.0
		sombra.begin_cap_mode = Line2D.LINE_CAP_ROUND
		sombra.end_cap_mode = Line2D.LINE_CAP_ROUND
		sombra.default_color = Color(0.0, 0.0, 0.0, 0.35)
		nodes_canvas.add_child(sombra)
		
		var seg := Line2D.new()
		seg.add_point(p1)
		seg.add_point(p2)
		seg.width = 4.0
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
