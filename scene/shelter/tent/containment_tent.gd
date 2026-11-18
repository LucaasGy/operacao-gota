extends Area2D

# Área segura inicial da fase onde o jogador entrega os componentes da vacina


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


# Protege o jogador, oculta seu sprite dentro da tenda e processa entrega de componente
func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("set_in_safe_area"):
		return

	body.set_in_safe_area(true)
	body.visible = false

	if body.has_method("deliver_component"):
		body.deliver_component()


# Remove a proteção de abrigo e volta a exibir o jogador ao sair da tenda
func _on_body_exited(body: Node2D) -> void:
	if not body.has_method("set_in_safe_area"):
		return

	body.set_in_safe_area(false)
	body.visible = true
