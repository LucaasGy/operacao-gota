extends Area2D

func _ready():
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D):
	if body.has_method("set_in_safe_area"):
		# 1. Dá a imunidade da área segura
		body.set_in_safe_area(true)
		
		# 2. Esconde o jogador para simular que ele entrou na tenda
		body.visible = false
		
		# 3. Entrega componente da vacina (se ele estiver carregando alguma)
		if body.has_method("deliver_component"):
			body.deliver_component()

func _on_body_exited(body: Node2D):
	if body.has_method("set_in_safe_area"):
		# 1. Tira a imunidade
		body.set_in_safe_area(false)
		
		# 2. Faz o jogador reaparecer ao sair da tenda
		body.visible = true
