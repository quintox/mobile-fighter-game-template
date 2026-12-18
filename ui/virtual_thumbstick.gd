class_name VirtualThumbstick
extends Node2D

## Touch thumbstick: a border ring, a semi-transparent body and a thumb that sets the direction.
## Drives the <prefix>left/right/up/down actions with analog strength, so InputBuffer reads it
## like a hardware stick. Tracks one finger, so the attack buttons stay usable at the same time.

@export var action_prefix: String = "p1_"
@export var radius: float = 90.0
@export var thumb_radius: float = 38.0
@export_range(0.0, 1.0) var deadzone: float = 0.2
## Touches up to this many radii from the center start the stick.
@export var touch_area_scale: float = 1.4

@export_group("Colors")
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var body_color: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var thumb_color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var border_width: float = 4.0

var _touch_index: int = -1
var _thumb_offset: Vector2 = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if handle_event(event):
		get_viewport().set_input_as_handled()


## Returns true if the event was used by the stick.
func handle_event(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and _is_in_touch_area(touch.position):
			_touch_index = touch.index
			_move_thumb(touch.position)
			return true
		if not touch.pressed and touch.index == _touch_index:
			release()
			return true
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_move_thumb(drag.position)
			return true
	return false


## Direction in the range -1..1 on each axis, after the deadzone. Y is positive down.
func get_axis() -> Vector2:
	var value := _thumb_offset / radius
	var length := value.length()
	if length <= deadzone:
		return Vector2.ZERO
	# Rescale so output starts at 0 at the deadzone edge and reaches 1 at the border
	return value.normalized() * minf((length - deadzone) / (1.0 - deadzone), 1.0)


func is_active() -> bool:
	return _touch_index != -1


func release() -> void:
	_touch_index = -1
	_thumb_offset = Vector2.ZERO
	_apply_actions()
	queue_redraw()


func _exit_tree() -> void:
	release()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, border_color, border_width, true)
	draw_circle(_thumb_offset, thumb_radius, thumb_color)


func _is_in_touch_area(screen_pos: Vector2) -> bool:
	return to_local(screen_pos).length() <= radius * touch_area_scale


func _move_thumb(screen_pos: Vector2) -> void:
	_thumb_offset = to_local(screen_pos).limit_length(radius)
	_apply_actions()
	queue_redraw()


func _apply_actions() -> void:
	var axis := get_axis()
	_set_action("left", maxf(-axis.x, 0.0))
	_set_action("right", maxf(axis.x, 0.0))
	_set_action("up", maxf(-axis.y, 0.0))
	_set_action("down", maxf(axis.y, 0.0))


func _set_action(direction: String, strength: float) -> void:
	var action := action_prefix + direction
	if not InputMap.has_action(action):
		return
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)
