extends Area2D

# Lista com os 3 tipos de abrigos do jogo
enum ShelterType {
	TENT,           # Tenda de Contenção
	MEDICAL_ROOM,   # Sala Médica
	RESEARCH_CORE   # Núcleo de Pesquisa
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
@export var shelter_type: ShelterType = ShelterType.MEDICAL_ROOM

# Usado apenas se for uma Sala Médica (Qual item ela guarda?)
@export var component_to_give: String = "" 

# --- VARIÁVEIS DE CONTROLE ---
var has_component: bool = true
var is_depleted: bool = false # Para o Núcleo de Pesquisa (Uso Único)

# Nó de imagem do abrigo e de imagem do componente
@onready var visual: Sprite2D = $Visual
@export var component_sprite: Sprite2D = null

func _ready():
	# Conecta os sensores de entrada e saída da área
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

# --- QUANDO O JOGADOR ENTRA NO ABRIGO ---
func _on_body_entered(body: Node2D):
	# Verifica se quem entrou é o jogador
	if not body.has_method("set_in_safe_area"):
		return

	# 1. REGRA GERAL: O abrigo protege da Nuvem de Desinformação
	body.set_in_safe_area(true)
	
	# 2. REGRAS ESPECÍFICAS (qual tipo do abrigo)
	match shelter_type:
		ShelterType.TENT:
			# A Tenda recebe o componente e atualiza o checkpoint
			if body.has_method("deliver_component"):
				body.deliver_component()
				
		ShelterType.MEDICAL_ROOM:
			# A Sala Médica entrega o componente e vira o novo checkpoint temporário
			if body.has_method("collect_component") and has_component:
				var collected = body.collect_component(component_to_give, global_position)
				if collected:
					has_component = false
					
					# Esconde a imagem do componente na sala
					if component_sprite != null:
						component_sprite.visible = false
					
		ShelterType.RESEARCH_CORE:
			# O Núcleo limpa a Bolha de Desinformação, mas só funciona uma vez e SE o jogador estiver com debuff
			if not is_depleted and body.get("is_debuffed") and body.has_method("remove_debuff_at_research_center"):
				body.remove_debuff_at_research_center()
				is_depleted = true

# --- QUANDO O JOGADOR SAI DO ABRIGO ---
func _on_body_exited(body: Node2D) -> void:
	# Avisa o jogador que ele voltou para a área de risco dos corredores
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)
		
	# Feedback Visual ao sair do Núcleo de Pesquisa (escurece indicando uso único da retirada do debuff)
	if shelter_type == ShelterType.RESEARCH_CORE and is_depleted:
		# A propriedade 'modulate' multiplica as cores. 
		# Usar 0.4 (40%) deixa o verde escuro/apagado, indicando que já foi usado.
		visual.modulate = Color(0.4, 0.4, 0.4, 1.0) 
