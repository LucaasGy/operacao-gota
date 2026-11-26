extends Area2D

# --- CONFIGURAÇÕES NO INSPECTOR ---
# Identificador do componente entregue ao jogador quando recoletado do chão
@export var component_type: String = "Syringe"


func _ready() -> void:
	body_entered.connect(_on_body_entered)


# Permite a recoleta da seringa pelo jogador e remove o item do chão
func _on_body_entered(body: Node2D) -> void:
	if body.has_method("collect_component") and body.collect_component(component_type):
		queue_free()
