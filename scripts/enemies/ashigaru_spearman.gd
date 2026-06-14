extends BasicGuard
class_name AshigaruSpearman

@export var attack_reach := 72.0


func _ready() -> void:
	patrol_distance = 145.0
	speed = 72.0
	chase_speed = 112.0
	chase_range = 285.0
	chase_vertical_tolerance = 38.0
	chase_deadzone = 34.0
	contact_damage = 1
	super._ready()
	_configure_spear_hitbox()


func _configure_spear_hitbox() -> void:
	var collision_shape := attack_area.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape == null:
		return

	var shape := collision_shape.shape as RectangleShape2D
	if shape == null:
		return

	shape.size = Vector2(attack_reach, 30.0)
	collision_shape.position = Vector2(18.0, 0.0)
