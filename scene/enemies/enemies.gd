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
@export var base_speed: float = 130.0
@export var closed_loop: bool = true # true = circuito fechado | false = vai e volta (ping-pong)

@export_group("Efeitos da Bolha de Desinformação")
@export var debuff_speed_multiplier: float = 1.6

@export_group("Acessibilidade")
# Número da fase: 1 a 5
@export_range(1, 5, 1) var phase_number: int = 1

# Tamanho e aparência do contorno
# Tamanho individual para cada fase (Index 0 = Fase 1, Index 1 = Fase 2...)
@export var radius_per_phase: Array[float] = [100.0, 140.0, 100.0, 120.0, 100.0]

@export var outline_width: float = 3.0
@export var outline_color: Color = Color("#FFFFFF")

@export_group("Aparência")
# Lista para guardar os SpriteFrames de cada fase
@export var skins_por_fase: Array[SpriteFrames] = []
# Lista para guardar as cores do símbolo de cada fase
@export var accessibility_colors: Array[Color] = []

# Escala individual de cada fase (Index 0 = Fase 1...)
var scale_by_phase: Array[Vector2] = [
	Vector2(0.279, 0.293), # Fase 1 - Rosa
	Vector2(0.286, 0.291), # Fase 2 - Amarelo
	Vector2(0.270, 0.277), # Fase 3 - Vermelho
	Vector2(0.273, 0.288), # Fase 4 - Azul
	Vector2(0.300, 0.300)  # Fase 5 - Verde
]

# --- VARIÁVEIS DE ESTADO ---
var current_speed: float
var direction: int = 1 # 1 = frente, -1 = trás
var current_debuff_behavior: DebuffBehavior = DebuffBehavior.NONE
var erratic_time: float = 0.0 # acelerar ou frear no efeito ERRATIC_PATTERN

# Animação
var is_dying: bool = false
var last_position: Vector2

# Referência automática ao trilho (PathFollow2D) onde o vírus estiver encaixado
var path_follow: PathFollow2D = null

# --- REFERÊNCIAS AOS NÓS ---
@onready var animation: AnimatedSprite2D = $Animation
@onready var accessibility_symbol: Line2D = $Animation/AccessibilitySymbol

func _ready():
	# Garante via código que todo vírus criado pertence ao grupo correto
	add_to_group("virus")
	
	current_speed = base_speed

	# Verifica se o vírus foi colocado dentro de um PathFollow2D na fase
	if get_parent() is PathFollow2D:
		path_follow = get_parent() as PathFollow2D
		path_follow.loop = closed_loop
		path_follow.rotates = false # Impede o sprite de ficar de cabeça para baixo nas curvas
		path_follow.rotation = 0.0
	
	# A fase 1 fica na posição 0 da lista, fase 2 na posição 1, etc.
	var skin_index = phase_number - 1
	
	# Verifica se a lista tem os 5 pacotes e se nenhum está vazio
	if skin_index < skins_por_fase.size() and skins_por_fase[skin_index] != null:
		animation.sprite_frames = skins_por_fase[skin_index]
	else:
		push_warning("Nenhuma skin configurada para o vírus na fase ", phase_number)
		
	# Configura a escala individual de acordo com a fase
	if skin_index < scale_by_phase.size():
		animation.scale = scale_by_phase[skin_index]
		animation.play("down")
	else:
		animation.scale = Vector2.ONE
		push_warning("Nenhuma escala configurada para o vírus na fase ", phase_number)
	
	_configure_accessibility_symbol()
	last_position = global_position

func _physics_process(delta: float):
	# Se a fase acabou, ele congela e ignora tudo abaixo
	if is_dying:
		return
	
	for body in get_overlapping_bodies():
		if body.has_method("take_damage") and not body.get("is_shielded"):
			body.take_damage()
	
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
			
	# --- LÓGICA DE ANIMAÇÃO ---
	# Calcula para onde o vírus realmente andou na tela
	var move_dir = global_position - last_position
	
	if move_dir.length() > 0.1:
		if abs(move_dir.x) > abs(move_dir.y):
			animation.play("right" if move_dir.x > 0 else "left")
		else:
			animation.play("down" if move_dir.y > 0 else "up")
			
	# Atualiza a posição para o frame seguinte
	last_position = global_position
	

# --- COLISÃO E DANO ---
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
			direction *= -1 # Inverte imediatamente o sentido atual do movimento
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
		direction *= -1 # Desinverte o sentido atual de volta ao normal

	current_debuff_behavior = DebuffBehavior.NONE
	current_speed = base_speed
	print(name, ": Comportamento normalizado.")

# Função que habilita modo de acessibilidade
func _configure_accessibility_symbol() -> void:
	var points := PackedVector2Array()
	
	var skin_index = phase_number - 1
	var radius: float = 30.0 # Valor de segurança
	
	# Pega o tamanho exato configurado para esta fase
	if skin_index < radius_per_phase.size():
		radius = radius_per_phase[skin_index]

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
	
	# --- LÓGICA DE COR ---
	if skin_index < accessibility_colors.size():
		accessibility_symbol.default_color = accessibility_colors[skin_index]
	else:
		accessibility_symbol.default_color = outline_color
	
	accessibility_symbol.visible = _is_accessibility_enabled()

func _is_accessibility_enabled() -> bool:
	var config := ConfigFile.new()
	if config.load("user://caderneta_gota.cfg") == OK:
		return bool(config.get_value("config", "alto_contraste", false))
	return false

func set_accessibility_enabled(ativado: bool) -> void:
	if accessibility_symbol != null:
		accessibility_symbol.visible = ativado

# Função chamada pelo LevelController quando a fase acaba
func start_death_sequence():
	is_dying = true
	animation.play("idle")
	
	# Cria a animação de sumir (fade out) de 1.0 para 0.0 em 2 segundos
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 2.0)

# --- DEBUG TEMPORÁRIO PARA TESTES ---
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		# TECLA 4: Simula o comando de vitória vindo do LevelController
		if event.keycode == KEY_4:
			print("DEBUG: Simulando megafone de vitória para os vírus...")
			get_tree().call_group("virus", "start_death_sequence")
