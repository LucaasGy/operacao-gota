extends Area2D

# --- CONSTANTES ---
# Mapeamento do identificador da ampola para o índice correspondente em ampoule_textures
const AMPOULE_TEXTURE_INDEX := {
	"Ampoule_Pink": 0,
	"Ampoule_Yellow": 1,
	"Ampoule_Red": 2,
	"Ampoule_Blue": 3,
	"Ampoule_Green": 4
}

# --- CONFIGURAÇÕES NO INSPECTOR ---
# Identificador do tipo de ampola atribuído ao ser derrubada pelo jogador
@export var component_type: String = ""

@export_group("Visuais")
# Texturas ordenadas por fase (0 = Rosa, 1 = Amarela, 2 = Vermelha, 3 = Azul, 4 = Verde)
@export var ampoule_textures: Array[Texture2D] = []

# --- REFERÊNCIAS AOS NÓS ---
@onready var visual: Sprite2D = $Visual


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_update_visuals()


# Seleciona e aplica a textura correspondente ao tipo da ampola derrubada
func _update_visuals() -> void:
	if visual == null:
		return

	var index: int = AMPOULE_TEXTURE_INDEX.get(component_type, -1)
	if index >= 0 and index < ampoule_textures.size() and ampoule_textures[index] != null:
		visual.texture = ampoule_textures[index]
	else:
		push_warning("Faltou configurar a textura no Inspector para a ampola: ", component_type)


# Permite a recoleta da ampola pelo jogador e remove o item do chão
func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect_component") and body.collect_component(component_type):
		queue_free()
