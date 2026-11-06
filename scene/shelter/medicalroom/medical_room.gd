extends Node2D

@export var component_to_give: String = "Syringe"
var has_component: bool = true

@onready var safe_zone: Area2D = $SafeZone
@onready var component: Sprite2D = $Component

func _ready():
	safe_zone.body_entered.connect(_on_body_entered)
	safe_zone.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(true)
		
		# Tenta coletar o item se a sala ainda tiver
		if has_component and body.has_method("collect_component"):
			var collected = body.collect_component(component_to_give, global_position)
			if collected:
				has_component = false
				if component != null:
					component.visible = false

func _on_body_exited(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)
