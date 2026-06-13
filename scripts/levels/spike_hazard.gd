extends Area2D
class_name SpikeHazard

@export var damage := 1
@export var respawn_on_hit := true
@export var knockback := Vector2(0, -260)

var cooling_down := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if cooling_down or not body.has_method("take_hit"):
		return

	cooling_down = true
	body.take_hit(damage, self, knockback)
	if respawn_on_hit and body.has_method("respawn_at_checkpoint"):
		await get_tree().create_timer(0.12).timeout
		body.respawn_at_checkpoint()
	await get_tree().create_timer(0.45).timeout
	cooling_down = false
