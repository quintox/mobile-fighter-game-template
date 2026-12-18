extends GutTest

var jab: MoveData


func before_each() -> void:
	jab = MoveData.new()
	jab.move_id = &"jab"
	jab.startup_frames = 4
	jab.active_frames = 3
	jab.recovery_frames = 8


func test_total_frames_is_startup_plus_active_plus_recovery() -> void:
	assert_eq(jab.get_total_frames(), 15)


func test_active_window_follows_startup() -> void:
	assert_false(jab.is_active_on_frame(3), "Frame 3 is still in startup")
	assert_true(jab.is_active_on_frame(4), "Frame 4 is active")
	assert_true(jab.is_active_on_frame(6), "Frame 6 is active")
	assert_false(jab.is_active_on_frame(7), "Frame 7 has entered recovery")
