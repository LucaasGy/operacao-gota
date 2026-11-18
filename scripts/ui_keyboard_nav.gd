extends Node

# --- CONSTANTES ---
# Nomes de botões reconhecidos como ação de voltar/fechar ao pressionar ESC
const KNOWN_BACK_BUTTONS := [
	"BackButton",
	"CancelButton",
	"CloseButton",
	"VoltarButton",
	"MainMenuButton",
	"StageSelectButton"
]

# Ordem de prioridade de modais sobrepostos que devem receber o foco inicial quando visíveis
const PRIORITY_MODAL_NAMES := [
	"PrologueModal",
	"OptionsMenu",
	"PauseMenu",
	"VictoryScreen",
	"GameOverScreen"
]

# --- VARIÁVEIS DE ESTADO ---
var _global_focus_style: StyleBoxFlat
var _last_scene_id: int = 0

# Gestão de alternância entre mouse e teclado para evitar destaque visual duplicado
var is_using_keyboard: bool = false
var last_hovered_button: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	_global_focus_style = StyleBoxFlat.new()
	_global_focus_style.bg_color = Color(0.098, 0.463, 0.824, 0.18)
	_global_focus_style.border_width_left = 4
	_global_focus_style.border_width_top = 4
	_global_focus_style.border_width_right = 4
	_global_focus_style.border_width_bottom = 5
	_global_focus_style.border_color = Color("#00B0FF")
	_global_focus_style.set_corner_radius_all(12)
	_global_focus_style.expand_margin_left = 4.0
	_global_focus_style.expand_margin_top = 4.0
	_global_focus_style.expand_margin_right = 4.0
	_global_focus_style.expand_margin_bottom = 4.0

	get_tree().node_added.connect(_on_node_added)
	_prepare_tree(get_tree().root)


# Monitora trocas de cena e garante que sempre haja um controle válido e habilitado focado
func _process(_delta: float) -> void:
	var viewport := get_viewport()
	if viewport == null:
		return

	var current_scene := get_tree().current_scene
	if current_scene != null and current_scene.get_instance_id() != _last_scene_id:
		_last_scene_id = current_scene.get_instance_id()
		_prepare_tree(current_scene)
		_configure_screen_neighbors(current_scene)
		_focus_initial_control(current_scene)
		return

	var focused_control := viewport.gui_get_focus_owner()
	if is_instance_valid(focused_control) and focused_control.is_visible_in_tree():
		if focused_control is BaseButton and (focused_control as BaseButton).disabled:
			_focus_initial_control(current_scene)
	else:
		_focus_initial_control(current_scene)


# Alterna o modo entre mouse e teclado/controle e trata o atalho global de voltar (ESC / Bola)
func _input(event: InputEvent) -> void:
	# 1. Alternância entre mouse e teclado/controle (evita hover e focus ativos simultaneamente)
	if (event is InputEventMouseMotion and event.relative.length() > 2.0) or event is InputEventMouseButton:
		if is_using_keyboard:
			is_using_keyboard = false
			get_tree().call_group("ui_buttons", "set_mouse_filter", Control.MOUSE_FILTER_STOP)

	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down") or \
		 event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or \
		 event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel") or \
		 event.is_action_pressed("ui_tab_prev") or event.is_action_pressed("ui_tab_next"):

		if not is_using_keyboard:
			is_using_keyboard = true
			get_tree().call_group("ui_buttons", "set_mouse_filter", Control.MOUSE_FILTER_IGNORE)

			var focus_owner := get_viewport().gui_get_focus_owner()
			if focus_owner == null:
				if is_instance_valid(last_hovered_button) and last_hovered_button.is_visible_in_tree() and last_hovered_button.focus_mode != Control.FOCUS_NONE:
					last_hovered_button.grab_focus()
				else:
					_focus_initial_control(get_tree().current_scene)

	# 2. Tratamento global de ESC / Bola (ui_cancel) para fechar overlays ou voltar telas
	if event.is_action_pressed("ui_cancel"):
		var current_scene := get_tree().current_scene
		if current_scene != null:
			# Não intercepta enquanto a tela de Opções estiver aguardando captura de tecla
			if "current_key_capture" in current_scene and not current_scene.current_key_capture.is_empty():
				return

			var options_overlay := current_scene.find_child("OptionsMenu", true, false)
			if is_instance_valid(options_overlay) and options_overlay.get("is_overlay_mode"):
				if "current_key_capture" in options_overlay and not options_overlay.current_key_capture.is_empty():
					return
				# Se um slider estiver em edição, deixa o OptionsMenu apenas sair da edição
				var overlay_focus := get_viewport().gui_get_focus_owner()
				if overlay_focus is HSlider and (overlay_focus as HSlider).editable:
					return
				options_overlay._on_back_pressed()
				get_viewport().set_input_as_handled()
				return

		# Se um slider da tela de Opções estiver em edição, deixa o OptionsMenu encerrar a edição
		var focused_control := get_viewport().gui_get_focus_owner()
		if focused_control is HSlider and (focused_control as HSlider).editable:
			return

		var viewport := get_viewport()
		if viewport != null and _try_trigger_back():
			viewport.set_input_as_handled()

	# 2. Tratamento global da tecla ESC para fechar overlays ou voltar telas
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			var current_scene := get_tree().current_scene
			if current_scene != null:
				# Não intercepta ESC enquanto a tela de Opções estiver aguardando captura de tecla
				if "current_key_capture" in current_scene and not current_scene.current_key_capture.is_empty():
					return

				var options_overlay := current_scene.find_child("OptionsMenu", true, false)
				if is_instance_valid(options_overlay) and options_overlay.get("is_overlay_mode"):
					if "current_key_capture" in options_overlay and not options_overlay.current_key_capture.is_empty():
						return
					options_overlay._on_back_pressed()
					get_viewport().set_input_as_handled()
					return

			var viewport := get_viewport()
			if viewport != null and _try_trigger_back():
				viewport.set_input_as_handled()


# Garante acionamento de botões focados com Enter mesmo quando não mapeado em "ui_accept"
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER) and not event.is_action("ui_accept"):
			var viewport := get_viewport()
			if viewport == null:
				return
			var focused_control := viewport.gui_get_focus_owner()
			if is_instance_valid(focused_control) and focused_control is BaseButton:
				var btn := focused_control as BaseButton
				if not btn.disabled and btn.is_visible_in_tree():
					if btn.toggle_mode:
						btn.button_pressed = not btn.button_pressed
					else:
						btn.pressed.emit()
					viewport.set_input_as_handled()


# --- CONFIGURAÇÃO AUTOMÁTICA DE CONTROLES ---
func _prepare_tree(node: Node) -> void:
	_configure_control(node)
	for child in node.get_children():
		_prepare_tree(child)


func _on_node_added(node: Node) -> void:
	_configure_control(node)
	call_deferred("_configure_control", node)


# Aplica estilo de foco, agrupa controles e sincroniza hover do mouse com foco do teclado
func _configure_control(node: Node) -> void:
	if not is_instance_valid(node) or not (node is Control):
		return

	if node is BaseButton or node is Slider:
		var ctrl := node as Control

		# Ignora botões bloqueados criados sem foco (ex: fases travadas no mapa)
		if node is BaseButton and node.disabled and ctrl.focus_mode == Control.FOCUS_NONE:
			return

		if not ctrl.is_in_group("ui_buttons"):
			ctrl.add_to_group("ui_buttons")

		var mouse_cb := _on_btn_mouse_entered.bind(ctrl)
		if not ctrl.mouse_entered.is_connected(mouse_cb):
			ctrl.mouse_entered.connect(mouse_cb)

		var focus_cb := _on_btn_focus_entered.bind(ctrl)
		if not ctrl.focus_entered.is_connected(focus_cb):
			ctrl.focus_entered.connect(focus_cb)

		# Preserva abas que propositalmente usam FOCUS_NONE
		if ctrl.focus_mode == Control.FOCUS_NONE and node.get_parent() != null and node.get_parent().name == "TabsHBox":
			return
		ctrl.focus_mode = Control.FOCUS_ALL

		# Clona o estilo de hover e aplica borda azul para padronizar o destaque visual no teclado
		var focus_style: StyleBoxFlat = _global_focus_style
		var hover_style := ctrl.get_theme_stylebox("hover")
		if hover_style is StyleBoxFlat:
			focus_style = (hover_style as StyleBoxFlat).duplicate()
			focus_style.border_width_left = 4
			focus_style.border_width_top = 4
			focus_style.border_width_right = 4
			focus_style.border_width_bottom = 5
			focus_style.border_color = Color("#00B0FF")

		ctrl.add_theme_stylebox_override("focus", focus_style)


func _on_btn_mouse_entered(btn: Control) -> void:
	# Impede que botões desabilitados roubem o foco ao passar o mouse
	if btn is BaseButton and btn.disabled:
		return
	last_hovered_button = btn
	if not is_using_keyboard and btn.focus_mode != Control.FOCUS_NONE:
		btn.grab_focus()


func _on_btn_focus_entered(btn: Control) -> void:
	last_hovered_button = btn


# Ajusta vizinhos de foco específicos da tela de Opções caso ainda não tenham sido vinculados
func _configure_screen_neighbors(scene: Node) -> void:
	if not is_instance_valid(scene):
		return

	var sfx_slider := scene.find_child("SfxSlider", true, false) as Control
	var fullscreen_toggle := scene.find_child("FullscreenToggle", true, false) as Control
	var accessibility_toggle := scene.find_child("AccessibilityToggle", true, false) as Control
	var reset_keys_btn := scene.find_child("ResetKeysButton", true, false) as Control

	if is_instance_valid(sfx_slider) and is_instance_valid(fullscreen_toggle):
		sfx_slider.focus_neighbor_bottom = fullscreen_toggle.get_path()
		fullscreen_toggle.focus_neighbor_top = sfx_slider.get_path()
	if is_instance_valid(accessibility_toggle) and is_instance_valid(reset_keys_btn):
		accessibility_toggle.focus_neighbor_bottom = reset_keys_btn.get_path()
		reset_keys_btn.focus_neighbor_top = accessibility_toggle.get_path()


# Define o primeiro elemento focado ao entrar em uma cena ou abrir um modal
func _focus_initial_control(scene: Node) -> void:
	if not is_instance_valid(scene):
		return

	# 1. Prioriza modais visíveis sobrepostos à cena
	for modal_name in PRIORITY_MODAL_NAMES:
		var modal := scene.find_child(modal_name, true, false)
		if is_instance_valid(modal) and modal is CanvasItem and (modal as CanvasItem).visible:
			var modal_buttons: Array[Control] = []
			_collect_focusables(modal, modal_buttons)
			if modal_buttons.size() > 0:
				modal_buttons[0].grab_focus()
				return

	# 2. Na tela de Opções, inicia o foco no primeiro slider (Volume Geral)
	var master_slider := scene.find_child("MasterSlider", true, false) as Control
	if is_instance_valid(master_slider) and master_slider.is_visible_in_tree():
		master_slider.grab_focus()
		return

	# 3. Nas demais telas, prioriza qualquer botão visível antes do BackButton do cabeçalho
	var candidates: Array[Control] = []
	_collect_focusables(scene, candidates)
	if candidates.size() == 0:
		return

	var back_btn := scene.find_child("BackButton", true, false) as Control
	for ctrl in candidates:
		if ctrl != back_btn:
			ctrl.grab_focus()
			return

	candidates[0].grab_focus()


# Procura e aciona o botão de voltar/fechar correspondente à tela atual fora das fases jogáveis
func _try_trigger_back() -> bool:
	var current_scene := get_tree().current_scene
	if current_scene == null:
		return false

	# Não interfere durante fases jogáveis (onde ESC é gerenciado pelo sistema de pausa)
	if current_scene.get("player") != null or current_scene.name.begins_with("Phase"):
		return false

	var prologue_modal := current_scene.find_child("PrologueModal", true, false)
	if is_instance_valid(prologue_modal) and prologue_modal.visible:
		prologue_modal.queue_free()
		var menu_box := current_scene.find_child("MarginContainer", true, false)
		if is_instance_valid(menu_box):
			menu_box.visible = true
		return true

	for button_name in KNOWN_BACK_BUTTONS:
		var btn := current_scene.find_child(button_name, true, false) as BaseButton
		if is_instance_valid(btn) and btn.is_visible_in_tree() and not btn.disabled:
			btn.pressed.emit()
			return true

	var buttons: Array[Control] = []
	_collect_focusables(current_scene, buttons)
	for ctrl in buttons:
		if ctrl is Button:
			var button_text := (ctrl as Button).text.to_upper()
			if "VOLTAR" in button_text or "FECHAR" in button_text:
				(ctrl as Button).pressed.emit()
				return true

	return false


# Coleta recursivamente todos os botões e sliders visíveis, habilitados e focáveis na subárvore
func _collect_focusables(node: Node, list: Array[Control]) -> void:
	if not is_instance_valid(node):
		return
	if node is CanvasItem and not (node as CanvasItem).visible:
		return

	if node is BaseButton or node is Slider:
		var ctrl := node as Control
		var is_disabled_button := (node is BaseButton and (node as BaseButton).disabled)
		if ctrl.focus_mode != Control.FOCUS_NONE and ctrl.is_visible_in_tree() and not is_disabled_button:
			list.append(ctrl)

	for child in node.get_children():
		_collect_focusables(child, list)
