extends Node
class_name Posture

signal posture_changed(current: float, maximum: float)
signal posture_broken

@export var max_posture := 3.0
@export var recovery_delay := 1.2
@export var recovery_speed := 1.0

var current_posture := 0.0
var broken := false
var recovery_timer := 0.0


func apply_posture_damage(amount: float) -> bool:
	if amount <= 0.0 or broken:
		return false

	current_posture = minf(current_posture + amount, max_posture)
	recovery_timer = recovery_delay
	posture_changed.emit(current_posture, max_posture)
	if current_posture >= max_posture:
		broken = true
		posture_broken.emit()
	return true


func recover(delta: float) -> void:
	if broken or current_posture <= 0.0:
		return

	if recovery_timer > 0.0:
		recovery_timer -= delta
		return

	current_posture = maxf(current_posture - recovery_speed * delta, 0.0)
	posture_changed.emit(current_posture, max_posture)


func reset_break() -> void:
	broken = false
	current_posture = 0.0
	recovery_timer = 0.0
	posture_changed.emit(current_posture, max_posture)
