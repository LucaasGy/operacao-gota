extends Area2D

# Enumeração dos efeitos possíveis durante a Bolha de Desinformação
enum DebuffBehavior {
	NONE,
	INVERT_ROUTE,     # Inverte o sentido da rota
	INCREASE_SPEED,   # Aumenta a velocidade de patrulha
	ERRATIC_PATTERN   # Altera o padrão para movimento oscilante/irregular
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export_group("Patrulha")
@export var base_speed: float = 120.0
@export var closed_loop: bool = true # true = circuito fechado | false = vai e volta (ping-pong)

@export_group("Efeitos da Bolha de Desinformação")
@export var debuff_speed_multiplier: float = 1.6

@export_group("Acessibilidade")
# Número da fase: 1 a 5
@export_range(1, 5, 1) var phase_number: int = 1

# Tamanho e aparência do contorno
@export var outline_radius: float = 30.0
@export var outline_width: float = 3.0
@export var outline_color: Color = Color("#FFFFFF")

# --- VARIÁVEIS DE ESTADO ---
var current_speed: float
var direction: int = 1 # 1 = frente, -1 = trás
var base_direction: int = 1
var current_debuff_behavior: DebuffBehavior = DebuffBehavior.NONE
var erratic_time: float = 0.0 # acelerar ou frear no efeito ERRATIC_PATTERN

# Referência automática ao trilho (PathFollow2D) onde o vírus estiver encaixado
var path_follow: PathFollow2D = null

# --- REFERÊNCIAS AOS NÓS ---
@onready var animation: AnimatedSprite2D = $Animation
@onready var accessibility_symbol: Line2D = $Animation/AccessibilitySymbol

func _ready():
	current_speed = base_speed

	# Conecta o sinal de colisão física com corpos (como o Player)
	body_entered.connect(_on_body_entered)

	# Verifica se o vírus foi colocado dentro de um PathFollow2D na fase
	if get_parent() is PathFollow2D:
		path_follow = get_parent() as PathFollow2D
		path_follow.loop = closed_loop
		path_follow.rotates = false # Impede o sprite de ficar de cabeça para baixo nas curvas
	
	_configure_accessibility_symbol()

func _physics_process(delta: float):
	if path_follow == null:
		return

	var step_speed = current_speed

	# Se o efeito sorteado na Bolha for padrão irregular, varia a velocidade em onda senoidal
	if current_debuff_behavior == DebuffBehavior.ERRATIC_PATTERN:
		erratic_time += delta * 8.0
		step_speed = base_speed * (1.2 + sin(erratic_time) * 0.8)

	# Move o patógeno ao longo da rota predefinida
	path_follow.progress += step_speed * direction * delta

	# Se a rota não for um circuito fechado (vai e volta), inverte ao chegar nas pontas
	if not closed_loop:
		if path_follow.progress_ratio >= 1.0:
			direction = -1
		elif path_follow.progress_ratio <= 0.0:
			direction = 1

# --- COLISÃO E DANO ---
# Função pra verificar se colidiu com Player
func _on_body_entered(body: Node2D):
	# Verifica se quem encostou no vírus tem a função de tomar dano (o Player)
	if body.has_method("take_damage"):
		body.take_damage()

# --- REAÇÃO À BOLHA DE DESINFORMAÇÃO ---
# Esta função será conectada ao sinal "debuff_state_changed" do Player
func on_player_debuff_changed(is_debuffed: bool):
	if is_debuffed:
		_apply_random_debuff_behavior()
	else:
		_restore_normal_behavior()

# Função pra sortear e aplicar debuff aos patógenos
func _apply_random_debuff_behavior():
	# Sorteia um dos 3 comportamentos
	var options = [
		DebuffBehavior.INVERT_ROUTE,
		DebuffBehavior.INCREASE_SPEED,
		DebuffBehavior.ERRATIC_PATTERN
	]
	current_debuff_behavior = options.pick_random()

	match current_debuff_behavior:
		DebuffBehavior.INVERT_ROUTE:
			base_direction = direction
			direction *= -1
			current_speed = base_speed
			print(name, ": Rota invertida pela Bolha!")

		DebuffBehavior.INCREASE_SPEED:
			current_speed = base_speed * debuff_speed_multiplier
			print(name, ": Velocidade aumentada pela Bolha!")

		DebuffBehavior.ERRATIC_PATTERN:
			erratic_time = 0.0
			print(name, ": Padrão de movimento alterado pela Bolha!")

# Função para retirar debuff dos patógenos
func _restore_normal_behavior():
	if current_debuff_behavior == DebuffBehavior.INVERT_ROUTE:
		direction = base_direction

	current_debuff_behavior = DebuffBehavior.NONE
	current_speed = base_speed
	print(name, ": Comportamento normalizado.")

# Função que habilita modo de acessibilidade
func _configure_accessibility_symbol() -> void:
	var points := PackedVector2Array()
	var radius := outline_radius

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
				Vector2(0, -radius),
				Vector2(radius, radius * 0.75),
				Vector2(-radius, radius * 0.75)
			])

		3:
			# Círculo
			for i in range(32):
				var angle := TAU * float(i) / 32.0
				points.append(
					Vector2(cos(angle), sin(angle)) * radius
				)

		4:
			# Pentágono
			for i in range(5):
				var angle := -PI / 2.0 + TAU * float(i) / 5.0
				points.append(
					Vector2(cos(angle), sin(angle)) * radius
				)

		5:
			# Hexágono
			for i in range(6):
				var angle := -PI / 2.0 + TAU * float(i) / 6.0
				points.append(
					Vector2(cos(angle), sin(angle)) * radius
				)

	accessibility_symbol.points = points
	accessibility_symbol.closed = true
	accessibility_symbol.width = outline_width
	accessibility_symbol.default_color = outline_color
	accessibility_symbol.visible = false # aqui vai mudar
