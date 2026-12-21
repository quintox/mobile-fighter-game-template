class_name InputBuffer
extends RefCounted

## Stores recent 3-button inputs (P, K, SP) and directional states for frame-lenient execution.

const BUFFER_WINDOW_FRAMES: int = 8
const DIRECTION_THRESHOLD: float = 0.4
## A double-tap counts only if its second press started at most this many frames ago.
const DOUBLE_TAP_BUFFER_FRAMES: int = 4


class BufferedAction:
	var button: MoveData.ButtonType
	var direction: MoveData.DirectionModifier
	var frame_timestamp: int

	func _init(
		p_button: MoveData.ButtonType, p_direction: MoveData.DirectionModifier, p_frame: int
	) -> void:
		button = p_button
		direction = p_direction
		frame_timestamp = p_frame


var player_prefix: String = "p1_"
var poll_hardware: bool = true
var virtual_axis: Vector2 = Vector2.ZERO
var current_frame: int = 0
var facing_direction: int = 1  # 1 = facing right, -1 = facing left
## Frame and length of the last down press that has ended (any down, also down-forward/back).
var last_down_release_frame: int = -1000
var last_down_hold_frames: int = 0
var _queue: Array[BufferedAction] = []
var _down_start_frame: int = -1
## Double-tap tracking for FORWARD and BACK (facing-relative, diagonals excluded).
var _held_horizontal := MoveData.DirectionModifier.NEUTRAL
var _release_frame := {
	MoveData.DirectionModifier.FORWARD: -1000, MoveData.DirectionModifier.BACK: -1000
}
var _press_frame := {
	MoveData.DirectionModifier.FORWARD: -1000, MoveData.DirectionModifier.BACK: -1000
}
## Release frame before the latest press, per direction. -1000 once consumed.
var _release_before_press := {
	MoveData.DirectionModifier.FORWARD: -1000, MoveData.DirectionModifier.BACK: -1000
}
## Last <prefix>dash_left/right press (a touch flick): screen side (-1 or 1) and frame.
var _dash_press_side: int = 0
var _dash_press_frame: int = -1000


func _init(p_prefix: String = "p1_", p_poll_hardware: bool = true) -> void:
	player_prefix = p_prefix
	poll_hardware = p_poll_hardware


func update(frame: int, p_facing: int) -> void:
	current_frame = frame
	facing_direction = p_facing
	_purge_expired()
	_track_down_press()
	_track_horizontal_taps()
	if poll_hardware:
		_poll_inputs()
		_poll_dash_actions()


func record_action(
	button: MoveData.ButtonType, direction: MoveData.DirectionModifier, frame: int = -1
) -> void:
	var stamp := current_frame if frame < 0 else frame
	_queue.append(BufferedAction.new(button, direction, stamp))


func get_relative_direction() -> MoveData.DirectionModifier:
	var raw_x := get_horizontal_axis()
	var raw_y := get_vertical_axis()

	if raw_y > DIRECTION_THRESHOLD:
		return MoveData.DirectionModifier.DOWN
	if raw_y < -DIRECTION_THRESHOLD:
		return MoveData.DirectionModifier.UP

	var forward_input := raw_x * facing_direction
	if forward_input > DIRECTION_THRESHOLD:
		return MoveData.DirectionModifier.FORWARD
	if forward_input < -DIRECTION_THRESHOLD:
		return MoveData.DirectionModifier.BACK

	return MoveData.DirectionModifier.NEUTRAL


func get_horizontal_axis() -> float:
	if not poll_hardware:
		return virtual_axis.x
	return Input.get_axis(player_prefix + "left", player_prefix + "right")


## Y is positive down, like the screen.
func get_vertical_axis() -> float:
	if not poll_hardware:
		return virtual_axis.y
	return Input.get_axis(player_prefix + "up", player_prefix + "down")


## World-space horizontal direction (-1, 0 or 1), also on diagonals.
func get_horizontal_direction() -> int:
	var raw_x := get_horizontal_axis()
	if raw_x > DIRECTION_THRESHOLD:
		return 1
	if raw_x < -DIRECTION_THRESHOLD:
		return -1
	return 0


## True for up, up-forward and up-back.
func is_holding_up() -> bool:
	return get_vertical_axis() < -DIRECTION_THRESHOLD


func is_holding_back() -> bool:
	return get_relative_direction() == MoveData.DirectionModifier.BACK


func is_holding_down() -> bool:
	return get_relative_direction() == MoveData.DirectionModifier.DOWN


func peek_latest() -> BufferedAction:
	_purge_expired()
	if _queue.is_empty():
		return null
	return _queue.back()


func consume_latest() -> BufferedAction:
	_purge_expired()
	if _queue.is_empty():
		return null
	return _queue.pop_back()


func clear() -> void:
	_queue.clear()


func _poll_inputs() -> void:
	var dir := get_relative_direction()

	if Input.is_action_just_pressed(player_prefix + "punch"):
		record_action(MoveData.ButtonType.PUNCH, dir)
	if Input.is_action_just_pressed(player_prefix + "kick"):
		record_action(MoveData.ButtonType.KICK, dir)
	if Input.is_action_just_pressed(player_prefix + "special"):
		record_action(MoveData.ButtonType.SPECIAL, dir)


func _poll_dash_actions() -> void:
	for side in [-1, 1]:
		var action := player_prefix + ("dash_right" if side == 1 else "dash_left")
		if InputMap.has_action(action) and Input.is_action_just_pressed(action):
			_dash_press_side = side
			_dash_press_frame = current_frame


## True if down was pressed for at most max_hold frames and released at most window frames ago.
func had_down_tap(max_hold: int, window: int) -> bool:
	return last_down_hold_frames <= max_hold and current_frame - last_down_release_frame <= window


func _track_down_press() -> void:
	var down := get_vertical_axis() > DIRECTION_THRESHOLD
	if down and _down_start_frame < 0:
		_down_start_frame = current_frame
	elif not down and _down_start_frame >= 0:
		last_down_hold_frames = current_frame - _down_start_frame
		last_down_release_frame = current_frame
		_down_start_frame = -1


## Returns FORWARD or BACK once after a double-tap (release, then press again within window
## frames), else NEUTRAL. Works the same for a stick flick and for keys. A press of
## <prefix>dash_left/right (a touch flick) also counts.
func consume_double_tap(window: int) -> MoveData.DirectionModifier:
	if _dash_press_side != 0 and current_frame - _dash_press_frame <= DOUBLE_TAP_BUFFER_FRAMES:
		var forward := _dash_press_side == facing_direction
		_dash_press_side = 0
		return MoveData.DirectionModifier.FORWARD if forward else MoveData.DirectionModifier.BACK
	for dir in [MoveData.DirectionModifier.FORWARD, MoveData.DirectionModifier.BACK]:
		var press: int = _press_frame[dir]
		if current_frame - press > DOUBLE_TAP_BUFFER_FRAMES:
			continue
		if press - _release_before_press[dir] <= window:
			_release_before_press[dir] = -1000
			return dir
	return MoveData.DirectionModifier.NEUTRAL


func _track_horizontal_taps() -> void:
	var dir := get_relative_direction()
	if dir != MoveData.DirectionModifier.FORWARD and dir != MoveData.DirectionModifier.BACK:
		dir = MoveData.DirectionModifier.NEUTRAL
	if dir == _held_horizontal:
		return
	if _held_horizontal != MoveData.DirectionModifier.NEUTRAL:
		_release_frame[_held_horizontal] = current_frame
	if dir != MoveData.DirectionModifier.NEUTRAL:
		_release_before_press[dir] = _release_frame[dir]
		_press_frame[dir] = current_frame
	_held_horizontal = dir


func _purge_expired() -> void:
	while (
		not _queue.is_empty() and (current_frame - _queue[0].frame_timestamp) > BUFFER_WINDOW_FRAMES
	):
		_queue.pop_front()
