extends Area2D

# Identificador do tipo de ampola atribuído ao ser derrubada pelo jogador
@export var component_type: String = ""

@export_group("Visuais")
# Texturas ordenadas por fase (0 = Rosa, 1 = Amarela, 2 = Vermelha, 3 = Azul, 4 = Verde)
@export var ampoule_textures: Array[Texture2D] = []

@onready var visual: Sprite2D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_visuals()


# Seleciona e aplica a textura correspondente ao tipo da ampola derrubada
func _update_visuals() -> void:
	var index: int = -1

	match component_type:
		"Ampoule_Pink":
			index = 0
		"Ampoule_Yellow":
			index = 1
		"Ampoule_Red":
			index = 2
		"Ampoule_Blue":
			index = 3
		"Ampoule_Green":
			index = 4

	if index >= 0 and index < ampoule_textures.size() and ampoule_textures[index] != null:
		visual.texture = ampoule_textures[index]
	else:
		push_warning("Faltou configurar a textura no Inspector para a ampola: ", component_type)


# Permite a recoleta da ampola pelo jogador e remove o item do chão
func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect_component") and body.collect_component(component_type):
		queue_free()
