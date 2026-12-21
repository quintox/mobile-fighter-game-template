class_name VirtualButton
extends Node2D

## Round touch button drawn like VirtualThumbstick: a border ring, a semi-transparent body
## and a label. The body fills with pressed_color while a finger is on it. A finger that slides
## onto the button presses it, and one that slides off releases it.

@export var action: String = ""
@export var label: String = ""
@export var radius: float = 52.0
@export var font_size: int = 26
## Opacity of the whole button.
@export_range(0.0, 1.0) var opacity: float = 0.85:
	set(value):
		opacity = value
		modulate.a = value

@export_group("Colors")
@export var border_color: Color = Color(1.0, 1.0, 1.0, 0.85)
@export var body_color: Color = Color(1.0, 1.0, 1.0, 0.18)
@export var pressed_color: Color = Color(0.2, 0.55, 0.9)
@export var label_color: Color = Color(1.0, 1.0, 1.0, 0.95)
@export var border_width: float = 4.0

## Touch indexes that are on the button now.
var _touches: Dictionary[int, bool] = {}


func _ready() -> void:
	modulate.a = opacity


func _input(event: InputEvent) -> void:
	if handle_event(event):
		get_viewport().set_input_as_handled()


## Returns true if the event was used by the button.
func handle_event(event: InputEvent) -> bool:
	var index := -1
	var pos := Vector2.ZERO
	var down := false
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		index = touch.index
		pos = touch.position
		down = touch.pressed
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		index = drag.index
		pos = drag.position
		down = true
	else:
		return false

	var was_on := _touches.has(index)
	var is_on := down and _contains(pos)
	if is_on == was_on:
		return is_on
	if is_on:
		_touches[index] = true
	else:
		_touches.erase(index)
	_update_pressed()
	return true


func is_pressed() -> bool:
	return not _touches.is_empty()


func release() -> void:
	_touches.clear()
	_update_pressed()


func _exit_tree() -> void:
	release()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, pressed_color if is_pressed() else body_color)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, 64, border_color, border_width, true)
	var font := ThemeDB.fallback_font
	var baseline := (font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	draw_string(
		font,
		Vector2(-radius, baseline),
		label,
		HORIZONTAL_ALIGNMENT_CENTER,
		radius * 2.0,
		font_size,
		label_color
	)


func _contains(screen_pos: Vector2) -> bool:
	return to_local(screen_pos).length() <= radius


func _update_pressed() -> void:
	if InputMap.has_action(action):
		if is_pressed():
			Input.action_press(action)
		else:
			Input.action_release(action)
	queue_redraw()
