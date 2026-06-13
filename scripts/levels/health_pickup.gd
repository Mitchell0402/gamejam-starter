extends Area2D
class_name HealthPickup

@export var heal_amount := 2

var consumed := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if consumed or not body.has_method("heal"):
		return

	consumed = true
	body.heal(heal_amount)
	monitoring = false
	visible = false
	await get_tree().create_timer(0.08).timeout
	queue_free()
