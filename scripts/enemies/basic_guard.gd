extends CharacterBody2D
class_name BasicGuard

signal defeated(enemy: Node)

@export var patrol_distance := 160.0
@export var speed := 95.0
@export var chase_speed := 135.0
@export var chase_range := 260.0
@export var chase_vertical_tolerance := 42.0
@export var chase_deadzone := 18.0
@export var contact_damage := 1

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var health = $Health
@onready var attack_area: Area2D = $AttackArea

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var start_x := 0.0
var direction: int = -1
var attack_cooldown := 0.0
var dead := false


func _ready() -> void:
	add_to_group("enemies")
	start_x = global_position.x
	health.died.connect(_on_died)
	attack_area.body_entered.connect(_on_attack_body_entered)


func _physics_process(delta: float) -> void:
	if dead:
		return

	if attack_cooldown > 0.0:
		attack_cooldown -= delta
	if not is_on_floor():
		velocity.y += gravity * delta

	var player := get_tree().get_first_node_in_group("player") as Node2D
	var can_chase := false
	var x_to_player := 0.0
	if player != null:
		x_to_player = player.global_position.x - global_position.x
		var y_gap := absf(player.global_position.y - global_position.y)
		can_chase = y_gap <= chase_vertical_tolerance and absf(x_to_player) <= chase_range

	if can_chase:
		if absf(x_to_player) <= chase_deadzone:
			velocity.x = move_toward(velocity.x, 0.0, chase_speed)
		else:
			direction = int(sign(x_to_player))
			velocity.x = direction * chase_speed
	else:
		if absf(global_position.x - start_x) > patrol_distance:
			direction *= -1
		velocity.x = direction * speed

	sprite.flip_h = direction < 0
	move_and_slide()


func take_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if dead:
		return

	if health.apply_damage(amount, source, knockback):
		velocity = knockback
		sprite.modulate = Color(1.0, 0.25, 0.25, 1.0)
		await get_tree().create_timer(0.08).timeout
		if is_instance_valid(sprite):
			sprite.modulate = Color(0.85, 0.25, 0.2, 1.0)


func _on_attack_body_entered(body: Node2D) -> void:
	if dead or attack_cooldown > 0.0:
		return
	if body.has_method("take_hit"):
		var knockback := global_position.direction_to(body.global_position).normalized() * 310.0
		body.take_hit(contact_damage, self, knockback)
		attack_cooldown = 0.9


func _on_died() -> void:
	dead = true
	defeated.emit(self)
	sprite.play("death")
	await get_tree().create_timer(0.35).timeout
	queue_free()
