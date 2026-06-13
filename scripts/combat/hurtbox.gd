extends Area2D
class_name Hurtbox

signal hit_received(amount: int, source: Node, knockback: Vector2)

@export var receiver_path: NodePath
@export var health_path: NodePath

var receiver: Node
var health


func _ready() -> void:
	receiver = get_node_or_null(receiver_path)
	if receiver == null:
		receiver = owner
	health = get_node_or_null(health_path)


func receive_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if receiver != null and receiver.has_method("take_hit"):
		receiver.take_hit(amount, source, knockback)
	elif health != null:
		health.apply_damage(amount, source, knockback)
	hit_received.emit(amount, source, knockback)
