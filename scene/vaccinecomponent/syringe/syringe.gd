extends Area2D

@export var component_type: String = "Syringe"

func _ready():
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D):
	if body.has_method("collect_component"):
		var collected = body.collect_component(component_type)
		if collected:
			queue_free()
