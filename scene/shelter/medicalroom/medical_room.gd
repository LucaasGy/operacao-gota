@tool
extends Node2D

@export_group("Configuração do Item")
@export var component_to_give: String = "Syringe":
	set(value):
		component_to_give = value
		_update_item_visual()

@export var component_texture: Texture2D:
	set(value):
		component_texture = value
		_update_item_visual()

@export var ampoule_scale: Vector2 = Vector2(0.35, 0.35):
	set(value):
		ampoule_scale = value
		_update_item_visual()

var has_component: bool = true

var _default_syringe_scale: Vector2
var _default_syringe_rotation: float
var _defaults_saved: bool = false

@onready var safe_zone: Area2D = $SafeZone
@onready var component: Sprite2D = $Component

func _ready():
	_update_item_visual()
	
	# Impede que a lógica de colisão rode dentro do editor
	if Engine.is_editor_hint():
		return
	
	safe_zone.body_entered.connect(_on_body_entered)
	safe_zone.body_exited.connect(_on_body_exited)

func _update_item_visual() -> void:
	var sprite: Sprite2D = get_node_or_null("Component")
	if sprite == null:
		return
	
	# Salva a escala e rotação originais da seringa antes de qualquer alteração
	if not _defaults_saved:
		_default_syringe_scale = sprite.scale
		_default_syringe_rotation = sprite.rotation_degrees
		_defaults_saved = true
	
	if component_texture != null:
		sprite.texture = component_texture
	
	if component_to_give == "Syringe":
		sprite.scale = _default_syringe_scale
		sprite.rotation_degrees = _default_syringe_rotation
	else:
		sprite.rotation_degrees = 0.0
		sprite.scale = ampoule_scale

func _on_body_entered(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(true)
		
		# Tenta coletar o item se a sala ainda tiver
		if has_component and body.has_method("collect_component"):
			var collected = body.collect_component(component_to_give, $SafeZone/Collision.global_position)
			if collected:
				has_component = false
				if component != null:
					component.visible = false

func _on_body_exited(body: Node2D):
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)
