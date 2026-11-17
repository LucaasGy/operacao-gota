extends Node

const BOTOES_VOLTAR_CONHECIDOS := [
	"BackButton",
	"CancelButton",
	"CloseButton",
	"VoltarButton",
	"MainMenuButton",
	"StageSelectButton"
]

var _estilo_foco_global: StyleBoxFlat
var _ultima_cena_id: int = 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	_estilo_foco_global = StyleBoxFlat.new()
	_estilo_foco_global.bg_color = Color(0.098, 0.463, 0.824, 0.18)
	_estilo_foco_global.border_width_left = 4
	_estilo_foco_global.border_width_top = 4
	_estilo_foco_global.border_width_right = 4
	_estilo_foco_global.border_width_bottom = 5
	_estilo_foco_global.border_color = Color("#00B0FF")
	_estilo_foco_global.set_corner_radius_all(12)
	_estilo_foco_global.expand_margin_left = 4.0
	_estilo_foco_global.expand_margin_top = 4.0
	_estilo_foco_global.expand_margin_right = 4.0
	_estilo_foco_global.expand_margin_bottom = 4.0
	
	get_tree().node_added.connect(_on_node_added)
	_preparar_arvore_atual(get_tree().root)

func _preparar_arvore_atual(no: Node) -> void:
	_configurar_controle(no)
	for filho in no.get_children():
		_preparar_arvore_atual(filho)

func _on_node_added(no: Node) -> void:
	_configurar_controle(no)
	call_deferred("_configurar_controle", no)

func _configurar_controle(no: Node) -> void:
	if not is_instance_valid(no) or not (no is Control):
		return
	
	if no is BaseButton or no is Slider:
		var ctrl := no as Control
		# Preserva abas que propositalmente usam FOCUS_NONE
		if ctrl.focus_mode == Control.FOCUS_NONE and no.get_parent() and no.get_parent().name == "TabsHBox":
			return
		ctrl.focus_mode = Control.FOCUS_ALL
		
		# Clona o estilo de hover do botão e adiciona borda azul brilhante para igualar o efeito do mouse
		var style_foco: StyleBoxFlat = _estilo_foco_global
		var style_hover := ctrl.get_theme_stylebox("hover")
		if style_hover is StyleBoxFlat:
			style_foco = (style_hover as StyleBoxFlat).duplicate()
			style_foco.border_width_left = 4
			style_foco.border_width_top = 4
			style_foco.border_width_right = 4
			style_foco.border_width_bottom = 5
			style_foco.border_color = Color("#00B0FF")
		
		ctrl.add_theme_stylebox_override("focus", style_foco)

func _process(_delta: float) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	
	var cena := get_tree().current_scene
	if cena != null and cena.get_instance_id() != _ultima_cena_id:
		_ultima_cena_id = cena.get_instance_id()
		_preparar_arvore_atual(cena)
		_configurar_vizinhos_da_tela(cena)
		_focar_inicial_da_tela(cena)
		return
	
	var focado := vp.gui_get_focus_owner()
	if is_instance_valid(focado) and focado.is_visible_in_tree():
		if focado is BaseButton and (focado as BaseButton).disabled:
			_focar_inicial_da_tela(cena)
	else:
		_focar_inicial_da_tela(cena)

func _configurar_vizinhos_da_tela(cena: Node) -> void:
	if not is_instance_valid(cena):
		return
	
	# Tela de Opções: conecta Áudio (esquerda) -> Vídeo/Acessibilidade (direita) -> Mapeamento de Teclas
	var sfx_slider := cena.find_child("SfxSlider", true, false) as Control
	var fullscreen_toggle := cena.find_child("FullscreenToggle", true, false) as Control
	var accessibility_toggle := cena.find_child("AccessibilityToggle", true, false) as Control
	var reset_keys_btn := cena.find_child("ResetKeysButton", true, false) as Control
	
	if is_instance_valid(sfx_slider) and is_instance_valid(fullscreen_toggle):
		sfx_slider.focus_neighbor_bottom = fullscreen_toggle.get_path()
		fullscreen_toggle.focus_neighbor_top = sfx_slider.get_path()
	if is_instance_valid(accessibility_toggle) and is_instance_valid(reset_keys_btn):
		accessibility_toggle.focus_neighbor_bottom = reset_keys_btn.get_path()
		reset_keys_btn.focus_neighbor_top = accessibility_toggle.get_path()

func _focar_inicial_da_tela(cena: Node) -> void:
	if not is_instance_valid(cena):
		return
	
	# 1. Prioriza modais abertos sobre a cena
	for nome_modal in ["PrologueModal", "OptionsMenu", "PauseMenu", "VictoryScreen", "GameOverScreen"]:
		var modal := cena.find_child(nome_modal, true, false)
		if is_instance_valid(modal) and modal is CanvasItem and (modal as CanvasItem).visible:
			var botoes_modal: Array[Control] = []
			_coletar_focaveis(modal, botoes_modal)
			if botoes_modal.size() > 0:
				botoes_modal[0].grab_focus()
				return
	
	# 2. Na Tela de Opções, começa no primeiro slider (Volume Geral)
	var master_slider := cena.find_child("MasterSlider", true, false) as Control
	if is_instance_valid(master_slider) and master_slider.is_visible_in_tree():
		master_slider.grab_focus()
		return
	
	# 3. Nas demais telas, coleta botões visíveis e evita focar o BackButton do cabeçalho se houver outros
	var candidatos: Array[Control] = []
	_coletar_focaveis(cena, candidatos)
	if candidatos.size() == 0:
		return
	
	var back_btn := cena.find_child("BackButton", true, false) as Control
	for ctrl in candidatos:
		if ctrl != back_btn:
			ctrl.grab_focus()
			return
	
	candidatos[0].grab_focus()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var cena_atual := get_tree().current_scene
			if cena_atual != null:
				if "captura_atual" in cena_atual and not cena_atual.captura_atual.is_empty():
					return
				var overlay_opcoes := cena_atual.find_child("OptionsMenu", true, false)
				if is_instance_valid(overlay_opcoes) and overlay_opcoes.get("modo_overlay"):
					if "captura_atual" in overlay_opcoes and not overlay_opcoes.captura_atual.is_empty():
						return
					overlay_opcoes._on_back_pressed()
					get_viewport().set_input_as_handled()
					return
			
			var vp := get_viewport()
			if vp != null and _tentar_acionar_voltar(vp):
				vp.set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and not event.is_action("ui_accept"):
			var vp := get_viewport()
			if vp == null:
				return
			var focado := vp.gui_get_focus_owner()
			if is_instance_valid(focado) and focado is BaseButton:
				var btn := focado as BaseButton
				if not btn.disabled and btn.is_visible_in_tree():
					if btn.toggle_mode:
						btn.button_pressed = not btn.button_pressed
					else:
						btn.pressed.emit()
					vp.set_input_as_handled()

func _tentar_acionar_voltar(_vp: Viewport) -> bool:
	var cena_atual := get_tree().current_scene
	if cena_atual == null:
		return false
	
	if cena_atual.get("player") != null or cena_atual.name.begins_with("Phase"):
		return false
	
	var prologo := cena_atual.find_child("PrologueModal", true, false)
	if is_instance_valid(prologo) and prologo.visible:
		prologo.queue_free()
		var menu_box := cena_atual.find_child("MarginContainer", true, false)
		if is_instance_valid(menu_box):
			menu_box.visible = true
		return true
	
	for nome_btn in BOTOES_VOLTAR_CONHECIDOS:
		var btn := cena_atual.find_child(nome_btn, true, false) as BaseButton
		if is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled:
			btn.pressed.emit()
			return true
	
	var botoes: Array[Control] = []
	_coletar_focaveis(cena_atual, botoes)
	for ctrl in botoes:
		if ctrl is Button:
			var txt := (ctrl as Button).text.to_upper()
			if "VOLTAR" in txt or "FECHAR" in txt:
				(ctrl as Button).pressed.emit()
				return true
	
	return false

func _coletar_focaveis(no: Node, lista: Array[Control]) -> void:
	if not is_instance_valid(no):
		return
	if no is CanvasItem and not (no as CanvasItem).visible:
		return
	
	if no is BaseButton or no is Slider:
		var ctrl := no as Control
		if ctrl.focus_mode != Control.FOCUS_NONE and ctrl.is_visible_in_tree():
			if no is BaseButton and (no as BaseButton).disabled:
				pass
			else:
				lista.append(ctrl)
	
	for filho in no.get_children():
		_coletar_focaveis(filho, lista)
