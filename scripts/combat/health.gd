extends Node
class_name Health

signal health_changed(current: int, maximum: int)
signal died()

@export var max_health: int = 3

var current_health: int = 0


func _ready() -> void:
	reset()


func reset() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func apply_damage(amount: int, _source: Node = null, _knockback: Vector2 = Vector2.ZERO) -> bool:
	if amount <= 0 or current_health <= 0:
		return false

	current_health = max(current_health - amount, 0)
	health_changed.emit(current_health, max_health)
	if current_health == 0:
		died.emit()
	return true


func heal(amount: int) -> bool:
	if amount <= 0 or current_health <= 0 or current_health >= max_health:
		return false

	current_health = min(current_health + amount, max_health)
	health_changed.emit(current_health, max_health)
	return true


func is_alive() -> bool:
	return current_health > 0
