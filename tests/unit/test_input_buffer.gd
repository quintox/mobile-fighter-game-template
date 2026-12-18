extends GutTest

var buffer: InputBuffer


func before_each() -> void:
	buffer = InputBuffer.new("p1_")
	buffer.update(10, 1)
	buffer.record_action(MoveData.ButtonType.KICK, MoveData.DirectionModifier.NEUTRAL, 10)


func test_buffered_kick_is_valid_6_frames_later() -> void:
	buffer.update(16, 1)
	assert_not_null(buffer.peek_latest())


func test_buffered_kick_expires_after_8_frame_window() -> void:
	buffer.update(20, 1)
	assert_null(buffer.peek_latest())


func test_up_forward_reads_as_up_and_keeps_horizontal_direction() -> void:
	var stick := InputBuffer.new("p1_", false)
	stick.virtual_axis = Vector2(0.7, -0.7)
	stick.update(1, 1)

	assert_eq(stick.get_relative_direction(), MoveData.DirectionModifier.UP)
	assert_true(stick.is_holding_up())
	assert_eq(stick.get_horizontal_direction(), 1)


func test_small_horizontal_input_has_no_direction() -> void:
	var stick := InputBuffer.new("p1_", false)
	stick.virtual_axis = Vector2(-0.2, -1.0)

	assert_eq(stick.get_horizontal_direction(), 0)


func test_short_down_press_counts_as_down_tap() -> void:
	var stick := InputBuffer.new("p1_", false)
	stick.virtual_axis = Vector2(0.0, 1.0)
	for frame in range(1, 4):
		stick.update(frame, 1)
	stick.virtual_axis = Vector2.ZERO
	stick.update(4, 1)

	assert_eq(stick.last_down_hold_frames, 3)
	assert_true(stick.had_down_tap(8, 10), "Tap within the window")
	stick.update(20, 1)
	assert_false(stick.had_down_tap(8, 10), "Window has passed")
