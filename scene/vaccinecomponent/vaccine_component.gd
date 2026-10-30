extends Area2D

# Qual é o tipo de componente que caiu no chão? (Seringa, Ampola_Amarela, etc.)
@export var component_type: String = ""

func _ready():
	# Conecta o sinal de sobreposição
	body_entered.connect(_on_body_entered)

# Função pra verificar se jogador coletou componente
func _on_body_entered(body: Node2D):
	# Verifica se quem pisou foi o jogador
	if body.has_method("collect_component"):
		
		# Tenta devolver o componente para o inventário do jogador
		var collected = body.collect_component(component_type)
		
		# Se a coleta foi um sucesso (retornou true), apaga o item do chão
		if collected:
			queue_free() # Destrói esta cena do jogo
