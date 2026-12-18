class_name Hitbox
extends Area2D

## Active attack volume spawned during a MoveData's active frames.

signal hit_landed(target_fighter: Node, move: MoveData, blocked: bool)

@export var owner_fighter: Node

var active_move: MoveData
var _shape: CollisionShape2D
var _rect_shape: RectangleShape2D
var _visual_debug: ColorRect
var _already_hit: Array[Node] = []


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = false
	monitorable = false

	_shape = CollisionShape2D.new()
	_rect_shape = RectangleShape2D.new()
	_shape.shape = _rect_shape
	add_child(_shape)

	_visual_debug = ColorRect.new()
	_visual_debug.color = Color(1.0, 0.15, 0.15, 0.55)
	_visual_debug.visible = false
	add_child(_visual_debug)

	area_entered.connect(_on_area_entered)


func activate(move: MoveData, facing_direction: int) -> void:
	active_move = move
	_already_hit.clear()

	var offset := Vector2(move.hitbox_offset.x * facing_direction, move.hitbox_offset.y)
	_rect_shape.size = move.hitbox_size
	_shape.position = offset

	_visual_debug.size = move.hitbox_size
	_visual_debug.position = offset - (move.hitbox_size * 0.5)
	_visual_debug.visible = true

	monitoring = true


func deactivate() -> void:
	monitoring = false
	active_move = null
	_already_hit.clear()
	_visual_debug.visible = false


func _on_area_entered(area: Area2D) -> void:
	if not monitoring or active_move == null:
		return
	if area is Hurtbox:
		var target: Node = area.owner_fighter
		if target == null or target == owner_fighter or _already_hit.has(target):
			return
		_already_hit.append(target)
		var blocked: bool = area.receive_hit(self, active_move, owner_fighter)
		hit_landed.emit(target, active_move, blocked)
