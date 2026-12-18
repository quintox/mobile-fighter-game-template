class_name Hurtbox
extends Area2D

## Vulnerable area attached to a Fighter that receives incoming Hitbox overlaps.

signal hit_received(hitbox: Hitbox, move: MoveData, attacker: Node)

@export var owner_fighter: Node
## Set by the owner while it handles hit_received.
var last_hit_blocked: bool = false

var _shape: CollisionShape2D
var _rect_shape: RectangleShape2D


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true

	_shape = CollisionShape2D.new()
	_rect_shape = RectangleShape2D.new()
	_rect_shape.size = Vector2(48.0, 110.0)
	_shape.shape = _rect_shape
	_shape.position = Vector2(0.0, -55.0)
	add_child(_shape)


func set_dimensions(size: Vector2) -> void:
	if _rect_shape:
		_rect_shape.size = size
		_shape.position = Vector2(0.0, -size.y * 0.5)


func get_size() -> Vector2:
	return _rect_shape.size if _rect_shape else Vector2.ZERO


## Returns true if the owner blocked the hit.
func receive_hit(hitbox: Hitbox, move: MoveData, attacker: Node) -> bool:
	last_hit_blocked = false
	hit_received.emit(hitbox, move, attacker)
	return last_hit_blocked
