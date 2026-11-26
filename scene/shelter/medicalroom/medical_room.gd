@tool
extends Node2D

# --- CONFIGURAÇÕES NO INSPECTOR ---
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

# --- VARIÁVEIS DE ESTADO ---
var has_component: bool = true

# Transformações originais do sprite da seringa preservadas antes de qualquer troca no editor/jogo
var _default_syringe_scale: Vector2 = Vector2.ONE
var _default_syringe_rotation: float = 0.0
var _defaults_saved: bool = false

# --- REFERÊNCIAS AOS NÓS ---
@onready var safe_zone: Area2D = $SafeZone
@onready var safe_zone_collision: Node2D = $SafeZone/Collision
@onready var component_sprite: Sprite2D = $Component


func _ready() -> void:
	_update_item_visual()

	# Impede que a lógica de colisão seja executada dentro do editor (@tool)
	if Engine.is_editor_hint():
		return

	safe_zone.body_entered.connect(_on_body_entered)
	safe_zone.body_exited.connect(_on_body_exited)


# --- VISUAL E COLISÕES ---
# Atualiza a textura, escala e rotação do item exibido na sala (funciona também no editor via @tool)
func _update_item_visual() -> void:
	# Usa get_node_or_null porque os setters das variáveis @export podem rodar antes do _ready()
	var sprite: Sprite2D = get_node_or_null("Component")
	if sprite == null:
		return

	# Salva escala e rotação padrão da seringa apenas na primeira execução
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


# Concede proteção de abrigo e tenta entregar o componente da sala ao jogador
func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("set_in_safe_area"):
		return

	body.set_in_safe_area(true)

	if has_component and body.has_method("collect_component"):
		var collected: bool = body.collect_component(component_to_give, safe_zone_collision.global_position)
		if collected:
			has_component = false
			if component_sprite != null:
				component_sprite.visible = false


# Remove o estado de abrigo quando o jogador sai da Sala Médica
func _on_body_exited(body: Node2D) -> void:
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)
