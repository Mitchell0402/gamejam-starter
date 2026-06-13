extends Area2D
class_name Hitbox

@export var damage: int = 1
@export var knockback_strength: float = 260.0
@export var active_on_ready: bool = false
@export var owner_path: NodePath

var owner_node: Node
var _active := false
var _hit_targets: Array[Area2D] = []


func _ready() -> void:
	owner_node = get_node_or_null(owner_path)
	if owner_node == null:
		owner_node = owner
	area_entered.connect(_on_area_entered)
	set_active(active_on_ready)


func set_active(active: bool) -> void:
	_active = active
	monitoring = active
	monitorable = active
	if active:
		_hit_targets.clear()

	for child: Node in get_children():
		if child is CollisionShape2D:
			child.disabled = not active


func _on_area_entered(area: Area2D) -> void:
	if not _active or _hit_targets.has(area):
		return
	if owner_node != null and owner_node.is_ancestor_of(area):
		return
	if not area.has_method("receive_hit"):
		return

	_hit_targets.append(area)
	var direction := Vector2.RIGHT
	if owner_node != null:
		direction = owner_node.global_position.direction_to(area.global_position)
	area.receive_hit(damage, owner_node, direction.normalized() * knockback_strength)
