extends Node2D

# --- CONSTANTES ---
# Cor aplicada ao núcleo após seu uso único ser consumido
const DEPLETED_COLOR: Color = Color(0.4, 0.4, 0.4, 1.0)

# --- VARIÁVEIS DE ESTADO ---
var is_depleted: bool = false

# --- REFERÊNCIAS AOS NÓS ---
@onready var safe_zone: Area2D = $SafeZone
@onready var decorations: Node2D = $Decorations
@onready var floor_layer: TileMapLayer = $Structure


func _ready() -> void:
	safe_zone.body_entered.connect(_on_body_entered)
	safe_zone.body_exited.connect(_on_body_exited)


# Concede abrigo e limpa a Bolha de Desinformação se o núcleo ainda estiver disponível
func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("set_in_safe_area"):
		return

	body.set_in_safe_area(true)

	if not is_depleted and body.get("is_debuffed") and body.has_method("remove_debuff_at_research_center"):
		body.remove_debuff_at_research_center()
		_deactivate_core()


# Remove o estado de abrigo quando o jogador deixa o núcleo
func _on_body_exited(body: Node2D) -> void:
	if body.has_method("set_in_safe_area"):
		body.set_in_safe_area(false)


# Marca o núcleo como utilizado e aplica feedback visual acinzentado
func _deactivate_core() -> void:
	is_depleted = true

	if decorations != null:
		decorations.modulate = DEPLETED_COLOR
	if floor_layer != null:
		floor_layer.modulate = DEPLETED_COLOR
