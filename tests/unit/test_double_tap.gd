extends GutTest

const FORWARD := MoveData.DirectionModifier.FORWARD
const BACK := MoveData.DirectionModifier.BACK
const NONE := MoveData.DirectionModifier.NEUTRAL
const WINDOW := 12
const RIGHT := Vector2(1.0, 0.0)
const LEFT := Vector2(-1.0, 0.0)

var stick: InputBuffer
var frame: int = 0


func before_each() -> void:
	stick = InputBuffer.new("p1_", false)
	frame = 0


func after_each() -> void:
	Input.action_release("p1_right")


func test_forward_double_tap_is_forward_once() -> void:
	_feed([RIGHT, RIGHT, Vector2.ZERO, Vector2.ZERO, RIGHT])
	assert_eq(stick.consume_double_tap(WINDOW), FORWARD)
	assert_eq(stick.consume_double_tap(WINDOW), NONE, "Consumed")


func test_back_double_tap_is_back() -> void:
	_feed([LEFT, Vector2.ZERO, LEFT])
	assert_eq(stick.consume_double_tap(WINDOW), BACK)


func test_facing_left_makes_left_forward() -> void:
	_feed([LEFT, Vector2.ZERO, LEFT], -1)
	assert_eq(stick.consume_double_tap(WINDOW), FORWARD)


func test_single_press_is_not_a_double_tap() -> void:
	_feed([Vector2.ZERO, RIGHT, RIGHT, RIGHT])
	assert_eq(stick.consume_double_tap(WINDOW), NONE)


func test_late_second_press_is_not_a_double_tap() -> void:
	var axes: Array = [RIGHT]
	for i in range(WINDOW + 1):
		axes.append(Vector2.ZERO)
	axes.append(RIGHT)
	_feed(axes)
	assert_eq(stick.consume_double_tap(WINDOW), NONE)


func test_second_press_at_window_edge_counts() -> void:
	var axes: Array = [RIGHT]
	for i in range(WINDOW):
		axes.append(Vector2.ZERO)
	axes.append(RIGHT)
	_feed(axes)
	assert_eq(stick.consume_double_tap(WINDOW), FORWARD)


func test_diagonal_does_not_count() -> void:
	_feed([Vector2(0.7, 0.7), Vector2.ZERO, Vector2(0.7, 0.7)])
	assert_eq(stick.consume_double_tap(WINDOW), NONE)


func test_double_tap_expires() -> void:
	_feed([RIGHT, Vector2.ZERO, RIGHT])
	for i in range(InputBuffer.DOUBLE_TAP_BUFFER_FRAMES + 1):
		_feed([RIGHT])
	assert_eq(stick.consume_double_tap(WINDOW), NONE)


func test_keyboard_double_tap() -> void:
	var keys := InputBuffer.new("p1_", true)
	var steps := [true, false, true]
	for i in range(steps.size()):
		if steps[i]:
			Input.action_press("p1_right")
		else:
			Input.action_release("p1_right")
		keys.update(i + 1, 1)
	assert_eq(keys.consume_double_tap(WINDOW), FORWARD)


func _feed(axes: Array, facing: int = 1) -> void:
	for axis in axes:
		frame += 1
		stick.virtual_axis = axis
		stick.update(frame, facing)
