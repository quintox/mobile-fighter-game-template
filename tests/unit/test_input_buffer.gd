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
