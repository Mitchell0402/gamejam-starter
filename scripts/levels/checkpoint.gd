extends Area2D
class_name Checkpoint

signal activated(position: Vector2)

var active := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("set_checkpoint"):
		return

	active = true
	body.set_checkpoint(global_position)
	activated.emit(global_position)
	modulate = Color(0.45, 1.0, 0.75, 1.0)
