extends Area2D

# Comportamentos possíveis sorteados durante o debuff da Bolha de Desinformação
enum DebuffBehavior {
	NONE,
	INVERT_ROUTE,     # Inverte o sentido da rota
	INCREASE_SPEED,   # Aumenta a velocidade de patrulha
	ERRATIC_PATTERN   # Alterna a velocidade em padrão oscilante/irregular
}

# --- CONSTANTES ---
const SAVE_PATH := "user://caderneta_gota.cfg"

# Opções válidas para o sorteio de debuff
const DEBUFF_OPTIONS: Array[DebuffBehavior] = [
	DebuffBehavior.INVERT_ROUTE,
	DebuffBehavior.INCREASE_SPEED,
	DebuffBehavior.ERRATIC_PATTERN
]

# Escala visual individual por fase (índice 0 = Fase 1 ...)
const SCALE_BY_PHASE: Array[Vector2] = [
	Vector2(0.279, 0.293), # Fase 1 - Rosa
	Vector2(0.286, 0.291), # Fase 2 - Amarelo
	Vector2(0.270, 0.277), # Fase 3 - Vermelho
	Vector2(0.273, 0.288), # Fase 4 - Azul
	Vector2(0.300, 0.300)  # Fase 5 - Verde
]

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Patrulha")
@export var base_speed: float = 150.0
@export var closed_loop: bool = true # true = circuito fechado | false = vai e volta (ping-pong)

@export_group("Efeitos da Bolha de Desinformação")
@export var debuff_speed_multiplier: float = 1.6

@export_group("Acessibilidade")
@export_range(1, 5, 1) var phase_number: int = 1

# Raio do contorno de acessibilidade por fase (índice 0 = Fase 1 ...)
@export var radius_per_phase: Array[float] = [100.0, 140.0, 100.0, 120.0, 100.0]
@export var outline_width: float = 3.0
@export var outline_color: Color = Color("#FFFFFF")

@export_group("Aparência")
# Pacotes de SpriteFrames correspondentes a cada fase
@export var skins_by_phase: Array[SpriteFrames] = []
# Cores do contorno de acessibilidade correspondentes a cada fase
@export var accessibility_colors: Array[Color] = []

# --- VARIÁVEIS DE ESTADO ---
var current_speed: float = 0.0
var direction: int = 1 # 1 = frente | -1 = trás
var current_debuff_behavior: DebuffBehavior = DebuffBehavior.NONE
var erratic_time: float = 0.0 # Acumulador da onda senoidal no efeito ERRATIC_PATTERN

var is_dying: bool = false
var last_position: Vector2

# Referência automática ao trilho (PathFollow2D) pai, caso exista
var path_follow: PathFollow2D = null

# --- REFERÊNCIAS AOS NÓS ---
@onready var animation: AnimatedSprite2D = $Animation
@onready var accessibility_symbol: Line2D = $Animation/AccessibilitySymbol


func _ready() -> void:
	# Garante que todo patógeno pertença ao grupo usado pelo LevelController
	add_to_group("virus")

	current_speed = base_speed

	# Configura o trilho automaticamente se o patógeno for filho de um PathFollow2D
	if get_parent() is PathFollow2D:
		path_follow = get_parent() as PathFollow2D
		path_follow.loop = closed_loop
		path_follow.rotates = false # Mantém o sprite sempre na vertical nas curvas
		path_follow.rotation = 0.0

	var phase_index: int = phase_number - 1

	# Aplica a skin configurada para a fase atual
	if phase_index >= 0 and phase_index < skins_by_phase.size() and skins_by_phase[phase_index] != null:
		animation.sprite_frames = skins_by_phase[phase_index]
	else:
		push_warning("Nenhuma skin configurada para o vírus na fase ", phase_number)

	# Aplica a escala visual correspondente à fase atual
	if phase_index >= 0 and phase_index < SCALE_BY_PHASE.size():
		animation.scale = SCALE_BY_PHASE[phase_index]
		animation.play("down")
	else:
		animation.scale = Vector2.ONE
		push_warning("Nenhuma escala configurada para o vírus na fase ", phase_number)

	_configure_accessibility_symbol()
	last_position = global_position


func _physics_process(delta: float) -> void:
	# Congela o patógeno durante a animação de morte/vitória
	if is_dying:
		return

	# Verifica contato contínuo com corpos que podem receber dano
	for body in get_overlapping_bodies():
		if body.has_method("take_damage") and not body.get("is_shielded"):
			body.take_damage()

	if path_follow == null:
		return

	var step_speed: float = current_speed

	# Oscila a velocidade em onda senoidal quando o debuff ativo é o padrão irregular
	if current_debuff_behavior == DebuffBehavior.ERRATIC_PATTERN:
		erratic_time += delta * 8.0
		step_speed = base_speed * (1.2 + sin(erratic_time) * 0.8)

	# Move o patógeno ao longo do trilho
	path_follow.progress += step_speed * direction * delta

	# Em rotas abertas (ping-pong), inverte o sentido ao atingir as extremidades
	if not closed_loop:
		if path_follow.progress_ratio >= 1.0:
			direction = -1
		elif path_follow.progress_ratio <= 0.0:
			direction = 1

	# Atualiza a animação direcional conforme o deslocamento real na tela
	var move_dir: Vector2 = global_position - last_position
	if move_dir.length() > 0.1:
		if absf(move_dir.x) > absf(move_dir.y):
			animation.play("right" if move_dir.x > 0.0 else "left")
		else:
			animation.play("down" if move_dir.y > 0.0 else "up")

	last_position = global_position


# --- DEBUG TEMPORÁRIO PARA TESTES ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# TECLA 4: Simula o comando de vitória enviado pelo LevelController
		if event.keycode == KEY_4:
			print("DEBUG: Simulando megafone de vitória para os vírus...")
			get_tree().call_group("virus", "start_death_sequence")


# --- REAÇÃO À BOLHA DE DESINFORMAÇÃO ---
# Callback conectado ao sinal "debuff_state_changed" do jogador
func on_player_debuff_changed(is_debuffed: bool) -> void:
	if is_debuffed:
		_apply_random_debuff_behavior()
	else:
		_restore_normal_behavior()


# Atualiza em tempo real a visibilidade do contorno de acessibilidade (chamado pelo menu de opções)
func set_accessibility_enabled(is_enabled: bool) -> void:
	if accessibility_symbol != null:
		accessibility_symbol.visible = is_enabled


# Executa a animação de desaparecimento ao concluir a fase (chamado via grupo "virus")
func start_death_sequence() -> void:
	is_dying = true
	animation.play("idle")

	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)


# Sorteia e aplica um dos três comportamentos alterados durante o debuff
func _apply_random_debuff_behavior() -> void:
	current_debuff_behavior = DEBUFF_OPTIONS.pick_random()

	match current_debuff_behavior:
		DebuffBehavior.INVERT_ROUTE:
			direction *= -1
			current_speed = base_speed
			print(name, ": Rota invertida pela Bolha!")
		DebuffBehavior.INCREASE_SPEED:
			current_speed = base_speed * debuff_speed_multiplier
			print(name, ": Velocidade aumentada pela Bolha!")
		DebuffBehavior.ERRATIC_PATTERN:
			erratic_time = 0.0
			print(name, ": Padrão de movimento alterado pela Bolha!")


# Restaura direção e velocidade padrão após o fim da Bolha de Desinformação
func _restore_normal_behavior() -> void:
	if current_debuff_behavior == DebuffBehavior.INVERT_ROUTE:
		direction *= -1

	current_debuff_behavior = DebuffBehavior.NONE
	current_speed = base_speed
	print(name, ": Comportamento normalizado.")


# Monta a forma geométrica e a cor do símbolo de alto contraste conforme a fase
func _configure_accessibility_symbol() -> void:
	var points := PackedVector2Array()
	var phase_index: int = phase_number - 1
	var radius: float = radius_per_phase[phase_index] if (phase_index >= 0 and phase_index < radius_per_phase.size()) else 30.0

	match phase_number:
		1:
			# Quadrado
			points = PackedVector2Array([
				Vector2(-radius, -radius),
				Vector2(radius, -radius),
				Vector2(radius, radius),
				Vector2(-radius, radius)
			])
		2:
			# Triângulo
			points = PackedVector2Array([
				Vector2(0.0, -radius),
				Vector2(radius, radius * 0.75),
				Vector2(-radius, radius * 0.75)
			])
		3:
			# Círculo
			for i in range(32):
				var angle := TAU * float(i) / 32.0
				points.append(Vector2(cos(angle), sin(angle)) * radius)
		4:
			# Pentágono
			for i in range(5):
				var angle := -PI / 2.0 + TAU * float(i) / 5.0
				points.append(Vector2(cos(angle), sin(angle)) * radius)
		5:
			# Hexágono
			for i in range(6):
				var angle := -PI / 2.0 + TAU * float(i) / 6.0
				points.append(Vector2(cos(angle), sin(angle)) * radius)

	accessibility_symbol.points = points
	accessibility_symbol.closed = true
	accessibility_symbol.width = outline_width

	if phase_index >= 0 and phase_index < accessibility_colors.size():
		accessibility_symbol.default_color = accessibility_colors[phase_index]
	else:
		accessibility_symbol.default_color = outline_color

	accessibility_symbol.visible = _is_accessibility_enabled()


# Lê do arquivo de configuração se o modo de alto contraste está ativo
func _is_accessibility_enabled() -> bool:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		return bool(config.get_value("config", "alto_contraste", false))
	return false
