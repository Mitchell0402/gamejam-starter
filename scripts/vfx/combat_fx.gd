extends Node2D
class_name CombatFx

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	sprite.animation_finished.connect(_on_animation_finished)


func play_fx(animation_name: StringName, flip_x := false, scale_multiplier := 1.0) -> void:
	sprite.flip_h = flip_x
	scale *= scale_multiplier
	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(animation_name):
		sprite.play(animation_name)
	else:
		queue_free()


func _on_animation_finished() -> void:
	queue_free()
