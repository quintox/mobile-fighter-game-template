extends FighterTestCase


func test_state_ticks_once_per_physics_frame() -> void:
	await wait_physics_frames(1)
	var state := p1.state_machine.current_state
	var start_elapsed := state.elapsed_frames
	var start_frame := p1.frame_count
	await wait_physics_frames(10)

	assert_eq(state, p1.state_machine.current_state, "Still in the same state")
	assert_eq(state.elapsed_frames - start_elapsed, p1.frame_count - start_frame)


func test_hitstop_pauses_the_state() -> void:
	await wait_physics_frames(1)
	var state := p1.state_machine.current_state
	var start_elapsed := state.elapsed_frames
	var start_frame := p1.frame_count
	p1.hitstop_remaining = 5
	await wait_physics_frames(10)

	var frames := p1.frame_count - start_frame
	assert_eq(state.elapsed_frames - start_elapsed, frames - 5, "5 hitstop frames did not tick")
