extends CharacterBody2D
class_name PlayerController

signal health_changed(current: int, maximum: int)
signal defeated

const SPEED := 240.0
const ACCELERATION := 1900.0
const AIR_ACCELERATION := 1150.0
const FRICTION := 2100.0
const JUMP_VELOCITY := -430.0
const DASH_SPEED := 560.0
const DASH_TIME := 0.15
const DASH_COOLDOWN := 0.45
const ATTACK_ACTIVE_TIME := 0.22
const ATTACK_RECOVERY_TIME := 0.18

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hitbox = $hitbox
@onready var attack_shape: CollisionShape2D = $hitbox/CollisionShape2D
@onready var health = $Health
@onready var camera: Camera2D = $Camera2D

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)
var facing_dir: int = 1
var is_attacking := false
var is_dashing := false
var is_defeated := false
var dash_timer := 0.0
var dash_cooldown_timer := 0.0
var invulnerable_timer := 0.0
var attack_index := 0
var checkpoint_position := Vector2.ZERO
var has_checkpoint := false


func _ready() -> void:
	add_to_group("player")
	hitbox.set_active(false)
	health.health_changed.connect(_on_health_changed)
	health.died.connect(_on_died)
	set_checkpoint(global_position)
	health_changed.emit(health.current_health, health.max_health)


func _physics_process(delta: float) -> void:
	if is_defeated:
		return

	_update_timers(delta)
	if Input.is_action_just_pressed("attack"):
		attack()
	if Input.is_action_just_pressed("dash") and dash_cooldown_timer <= 0.0:
		_start_dash()

	if is_dashing:
		velocity.x = DASH_SPEED * facing_dir
		velocity.y = 0.0
	else:
		_apply_movement(delta)

	move_and_slide()
	_update_animation()


func attack() -> void:
	if is_attacking or is_defeated:
		return

	is_attacking = true
	attack_index = (attack_index % 3) + 1
	var attack_animation := "attack%d" % attack_index
	sprite.speed_scale = 2.6
	sprite.play(attack_animation)
	attack_shape.position.x = 28.0 * facing_dir
	hitbox.set_active(true)
	await get_tree().create_timer(ATTACK_ACTIVE_TIME).timeout
	hitbox.set_active(false)
	await get_tree().create_timer(ATTACK_RECOVERY_TIME).timeout
	sprite.speed_scale = 1.0
	is_attacking = false


func take_hit(amount: int, source: Node = null, knockback: Vector2 = Vector2.ZERO) -> void:
	if invulnerable_timer > 0.0 or is_defeated:
		return

	if health.apply_damage(amount, source, knockback):
		invulnerable_timer = 0.75
		velocity = knockback
		sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
		_shake_camera(4.0, 0.08)


func heal(amount: int) -> void:
	if health.heal(amount):
		sprite.modulate = Color(0.55, 1.0, 0.7, 1.0)
		await get_tree().create_timer(0.12).timeout
		if is_instance_valid(sprite) and invulnerable_timer <= 0.0:
			sprite.modulate = Color.WHITE


func set_checkpoint(position: Vector2) -> void:
	checkpoint_position = position
	has_checkpoint = true


func respawn_at_checkpoint() -> void:
	if not has_checkpoint:
		return

	is_defeated = false
	is_attacking = false
	is_dashing = false
	dash_timer = 0.0
	invulnerable_timer = 1.0
	hitbox.set_active(false)
	health.reset()
	global_position = checkpoint_position
	velocity = Vector2.ZERO
	sprite.speed_scale = 1.0
	sprite.modulate = Color(0.8, 0.9, 1.0, 1.0)
	sprite.play("idle")
	set_physics_process(true)


func _apply_movement(delta: float) -> void:
	var input_axis := Input.get_axis("move_left", "move_right")
	if input_axis != 0.0:
		facing_dir = int(sign(input_axis))
		sprite.flip_h = facing_dir < 0
		var accel := ACCELERATION if is_on_floor() else AIR_ACCELERATION
		velocity.x = move_toward(velocity.x, input_axis * SPEED, accel * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, FRICTION * delta)

	if not is_on_floor():
		velocity.y += gravity * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY


func _start_dash() -> void:
	is_dashing = true
	dash_timer = DASH_TIME
	dash_cooldown_timer = DASH_COOLDOWN
	_shake_camera(2.0, 0.06)


func _update_timers(delta: float) -> void:
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
	if invulnerable_timer > 0.0:
		invulnerable_timer -= delta
		if invulnerable_timer <= 0.0:
			sprite.modulate = Color.WHITE
	if dash_timer > 0.0:
		dash_timer -= delta
		if dash_timer <= 0.0:
			is_dashing = false


func _update_animation() -> void:
	if is_attacking:
		return
	if not is_on_floor():
		if velocity.y < -60.0:
			sprite.play("jump_start")
		elif velocity.y > 80.0:
			sprite.play("jump_fall")
		else:
			sprite.play("jump_apex")
	elif absf(velocity.x) > 20.0:
		sprite.play("run")
	else:
		sprite.play("idle")


func _shake_camera(strength: float, duration: float) -> void:
	var original_offset := camera.offset
	camera.offset = Vector2(randf_range(-strength, strength), randf_range(-strength, strength))
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(camera):
		camera.offset = original_offset


func _on_health_changed(current: int, maximum: int) -> void:
	health_changed.emit(current, maximum)


func _on_died() -> void:
	is_defeated = true
	hitbox.set_active(false)
	sprite.play("death")
	defeated.emit()
