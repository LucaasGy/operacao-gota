extends Area2D

@export var component_type: String = ""

@export_group("Visuais")
# Aqui você vai arrastar as 5 imagens de ampolas no Inspector
@export var ampoule_textures: Array[Texture2D] = []

@onready var visual: Sprite2D = $Visual

func _ready():
	body_entered.connect(_on_body_entered)
	_update_visuals()

func _update_visuals():
	var index = -1
	
	# Mapeia o nome que caiu do inventário para a posição na sua lista do Inspector
	# Ex: Index 0 = Rosa (Fase 1), Index 1 = AmareloFase 2)...
	match component_type:
		"Ampoule_Pink": index = 0
		"Ampoule_Yellow": index = 1
		"Ampoule_Red": index = 2
		"Ampoule_Blue": index = 3
		"Ampoule_Green": index = 4 # (Ajuste os nomes para as cores exatas do seu jogo)
		
	# Se achou a posição correta aplica a textura
	if index >= 0 and index < ampoule_textures.size() and ampoule_textures[index] != null:
		visual.texture = ampoule_textures[index]
	else:
		push_warning("Faltou configurar a textura no Inspector para a ampola: ", component_type)

func _on_body_entered(body: Node2D):
	if body.has_method("collect_component"):
		var collected = body.collect_component(component_type)
		if collected:
			queue_free()
