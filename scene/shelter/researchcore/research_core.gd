extends Node2D

var is_depleted: bool = false

@onready var safe_zone: Area2D = $SafeZone
@onready var decorations: Node2D = $Decorations
@onready var floor: TileMapLayer = $Structure

func _ready():
	safe_zone.body_entered.connect(_on_body_entered)
	safe_zone.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(true)
		
		# Tenta limpar a Bolha se a sala estiver ativa e o jogador infectado
		if not is_depleted and body.get("is_debuffed") and body.has_method("remove_debuff_at_research_center"):
			body.remove_debuff_at_research_center()
			_desativar_nucleo()

func _on_body_exited(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)

func _desativar_nucleo():
	is_depleted = true
	var color_grey = Color(0.4, 0.4, 0.4, 1.0)
	
	if decorations != null:
		decorations.modulate = color_grey
	if floor != null:
		floor.modulate = color_grey
