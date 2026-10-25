extends CharacterBody2D

# Velocidade de movimento do personagem
@export var speed: float = 200.0

# --- FLAGS DE ESTADO DO GDD ---
var is_debuffed: bool = false
var is_shielded: bool = false
var has_item: bool = false

# --- SINAIS (Avisam a Fase que algo aconteceu) ---
signal debuff_state_changed(is_active: bool)

func _physics_process(delta):
	# 1. Pega a direção que o jogador apertou (setinhas ou WASD)
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	
	# 2. Mecânica do GDD: Inverte os controles se a Bolha de Desinformação estiver ativa
	if is_debuffed:
		direction *= -1
		
	# 3. Aplica a velocidade baseada na direção escolhida
	if direction:
		velocity = direction * speed
	else:
		velocity = Vector2.ZERO
		
	# 4. Função nativa da Godot que move e desliza o personagem pelas paredes
	move_and_slide()
