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

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	
	_estilo_foco_global = StyleBoxFlat.new()
	_estilo_foco_global.draw_center = false
	_estilo_foco_global.border_width_left = 4
	_estilo_foco_global.border_width_top = 4
	_estilo_foco_global.border_width_right = 4
	_estilo_foco_global.border_width_bottom = 4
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
		ctrl.add_theme_stylebox_override("focus", _estilo_foco_global)

func _process(_delta: float) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	
	var focado := vp.gui_get_focus_owner()
	if is_instance_valid(focado) and focado.is_visible_in_tree():
		if focado is BaseButton and (focado as BaseButton).disabled:
			_focar_primeiro_disponivel()
	else:
		_focar_primeiro_disponivel()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var cena_atual := get_tree().current_scene
			if cena_atual != null:
				# Não intercepta ESC se a Tela de Opções estiver aguardando uma tecla para remapear
				if "captura_atual" in cena_atual and not cena_atual.captura_atual.is_empty():
					return
				# Se as Opções estiverem abertas como overlay sobre o Pause, fecha apenas as Opções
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
		# Só dispara manualmente se o jogador tiver removido KEY_ENTER de "ui_accept" no InputMap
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
	
	# Ignora fases jogáveis para não interferir no PauseMenu / LevelController
	if cena_atual.get("player") != null or cena_atual.name.begins_with("Phase"):
		return false
	
	# Fecha o modal de Prólogo caso esteja aberto sobre o Menu Principal
	var prologo := cena_atual.find_child("PrologueModal", true, false)
	if is_instance_valid(prologo) and prologo.visible:
		prologo.queue_free()
		var menu_box := cena_atual.find_child("CenterContainer", true, false)
		if is_instance_valid(menu_box):
			menu_box.visible = true
		return true
	
	# Procura botões padrão de voltar/cancelar na tela atual
	for nome_btn in BOTOES_VOLTAR_CONHECIDOS:
		var btn := cena_atual.find_child(nome_btn, true, false) as BaseButton
		if is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled:
			btn.pressed.emit()
			return true
	
	# Fallback: procura qualquer botão visível contendo "VOLTAR" ou "FECHAR"
	var botoes: Array[Control] = []
	_coletar_focaveis(cena_atual, botoes)
	for ctrl in botoes:
		if ctrl is Button:
			var txt := (ctrl as Button).text.to_upper()
			if "VOLTAR" in txt or "FECHAR" in txt:
				(ctrl as Button).pressed.emit()
				return true
	
	return false

func _focar_primeiro_disponivel() -> void:
	var candidatos: Array[Control] = []
	_coletar_focaveis(get_tree().root, candidatos)
	if candidatos.size() > 0:
		candidatos[-1].grab_focus()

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