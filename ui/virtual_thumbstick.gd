class_name VirtualThumbstick
extends Node2D

## Touch thumbstick: a border ring, a semi-transparent body and a thumb that sets the direction.
## Drives the <prefix>left/right/up/down actions with analog strength, so InputBuffer reads it
## like a hardware stick. Tracks one finger, so the attack buttons stay usable at the same time.
## With floating on, the stick is hidden until a touch lands in floating_area, then it shows
## with its center at that touch and hides again when the finger lifts.
## A flick (a quick sideways swipe, then a lift) presses <prefix>dash_left or dash_right for a
## moment, which InputBuffer reads as a double-tap.

@export var action_prefix: String = "p1_"
@export var radius: float = 90.0
@export var thumb_radius: float = 38.0
@export_range(0.0, 1.0) var deadzone: float = 0.2
## Touches up to this many radii from the center start the stick.
@export var touch_area_scale: float = 1.4
@export var floating: bool = false:
	set(value):
		floating = value
		visible = not floating or is_active()
## Part of the visible screen that starts a floating stick, as fractions of its size.
@export var floating_area: Rect2 = Rect2(0.0, 0.0, 0.5, 1.0)

@export_group("Flick")
## Most seconds from touch to lift for a swipe to count as a flick.
@export var flick_max_time: float = 0.2
## Least sideways travel for a flick, as a fraction of radius.
@export var flick_min_distance: float = 0.5
## Most vertical travel for a flick, as a fraction of its sideways travel.
@export var flick_max_slope: float = 0.5

@export_group("Colors")
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var body_color: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var thumb_color: Color = Color(1.0, 1.0, 1.0, 0.9)
@export var border_width: float = 4.0

var _touch_index: int = -1
var _thumb_offset: Vector2 = Vector2.ZERO
var _touch_start: Vector2 = Vector2.ZERO
var _touch_time: float = 0.0
## Dash action held after a flick, and the physics frame after which it is released.
var _dash_action: String = ""
var _dash_release_frame: int = 0


func _input(event: InputEvent) -> void:
	if handle_event(event):
		get_viewport().set_input_as_handled()


## Returns true if the event was used by the stick.
func handle_event(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed and _touch_index == -1 and _is_in_touch_area(touch.position):
			if floating:
				global_position = touch.position
				show()
			_touch_index = touch.index
			_touch_start = touch.position
			_touch_time = 0.0
			_move_thumb(touch.position)
			return true
		if not touch.pressed and touch.index == _touch_index:
			_check_flick(touch.position)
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
	if floating:
		hide()
	queue_redraw()


func _exit_tree() -> void:
	release()
	_release_dash()


func _process(delta: float) -> void:
	if is_active():
		_touch_time += delta


func _physics_process(_delta: float) -> void:
	if _dash_action != "" and Engine.get_physics_frames() > _dash_release_frame:
		_release_dash()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, border_color, border_width, true)
	draw_circle(_thumb_offset, thumb_radius, thumb_color)


func _is_in_touch_area(screen_pos: Vector2) -> bool:
	if floating:
		var screen := get_viewport_rect()
		var area := Rect2(
			screen.position + floating_area.position * screen.size, floating_area.size * screen.size
		)
		return area.has_point(screen_pos)
	return to_local(screen_pos).length() <= radius * touch_area_scale


func _move_thumb(screen_pos: Vector2) -> void:
	_thumb_offset = to_local(screen_pos).limit_length(radius)
	_apply_actions()
	queue_redraw()


func _check_flick(lift_pos: Vector2) -> void:
	var travel := lift_pos - _touch_start
	if _touch_time > flick_max_time:
		return
	if absf(travel.x) < radius * flick_min_distance:
		return
	if absf(travel.y) > absf(travel.x) * flick_max_slope:
		return
	_release_dash()
	var action := action_prefix + ("dash_right" if travel.x > 0.0 else "dash_left")
	if not InputMap.has_action(action):
		return
	# Hold it for one full physics frame so the fighter reads it as just pressed
	Input.action_press(action)
	_dash_action = action
	_dash_release_frame = Engine.get_physics_frames() + 1


func _release_dash() -> void:
	if _dash_action != "":
		Input.action_release(_dash_action)
		_dash_action = ""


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
