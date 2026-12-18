extends FighterTestCase

const UP := Vector2(0.0, -1.0)
const UP_FORWARD := Vector2(0.7, -0.7)
const UP_BACK := Vector2(-0.7, -0.7)


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	# Spawn P1 now: a fighter is not on the floor during its first physics frame
	assert_not_null(p1)
	# Keep P2 far away so its pushbox does not block horizontal jumps
	p2.position.x = 900.0


func test_up_enters_jump_and_stays_grounded_during_prejump() -> void:
	await advance_frames(2)
	var floor_y := p1.global_position.y
	_hold(UP)
	await advance_frames(p1.data.prejump_frames)

	assert_eq(state_of(p1), &"Jump")
	assert_almost_eq(p1.global_position.y, floor_y, 0.5, "On the ground for prejump_frames")
	await advance_frames(1)
	assert_lt(p1.global_position.y, floor_y, "Leaves the ground on the next frame")


func test_neutral_jump_rises_and_lands_in_idle() -> void:
	await advance_frames(2)
	var start := p1.global_position
	_hold(UP)
	var peak := await _track_peak(20)
	_hold(Vector2.ZERO)

	assert_lt(peak, start.y - 50.0, "P1 rose at least 50 px")
	assert_almost_eq(p1.global_position.x, start.x, 0.5, "Neutral jump has no drift")
	await _wait_for_state(&"Idle", 90)
	assert_eq(state_of(p1), &"Idle", "P1 landed in Idle")
	assert_almost_eq(p1.global_position.y, start.y, 1.0, "Back on the floor")


func test_up_forward_jumps_forward() -> void:
	await advance_frames(2)
	var start_x := p1.global_position.x
	_hold(UP_FORWARD)
	await advance_frames(p1.data.prejump_frames + 15)

	assert_eq(state_of(p1), &"Jump", "Diagonal up-forward jumps, not walks")
	assert_gt(p1.global_position.x, start_x + 30.0, "P1 moved forward in the air")


func test_up_back_jumps_back() -> void:
	await advance_frames(2)
	var start_x := p1.global_position.x
	_hold(UP_BACK)
	await advance_frames(p1.data.prejump_frames + 15)

	assert_eq(state_of(p1), &"Jump")
	assert_lt(p1.global_position.x, start_x - 30.0, "P1 moved back in the air")


func test_direction_cannot_change_in_the_air() -> void:
	await advance_frames(2)
	_hold(UP)
	await advance_frames(p1.data.prejump_frames + 2)
	var air_x := p1.global_position.x
	_hold(Vector2(1.0, 0.0))
	await advance_frames(10)

	assert_almost_eq(p1.global_position.x, air_x, 0.5, "No air steering")


func test_down_tap_then_up_forward_is_super_jump() -> void:
	await advance_frames(2)
	await _tap_down(3)
	_hold(UP_FORWARD)
	await advance_frames(2)

	var jump := p1.state_machine.current_state as FighterJumpState
	assert_not_null(jump, "P1 is jumping")
	assert_true(jump.is_super_jump, "Down tap then up gives a super jump")


func test_super_jump_goes_further_at_same_height() -> void:
	await advance_frames(2)
	var normal := await _jump_and_land(false)
	var super_jump := await _jump_and_land(true)

	var scale := p1.data.super_jump_distance_scale
	assert_almost_eq(super_jump.x / normal.x, scale, 0.1, "Distance is scaled")
	assert_almost_eq(super_jump.y, normal.y, 2.0, "Same height")


func test_long_crouch_then_up_is_normal_jump() -> void:
	await advance_frames(2)
	await _tap_down(p1.data.super_jump_tap_max_frames + 10)
	_hold(UP)
	await advance_frames(2)

	assert_eq(state_of(p1), &"Jump")
	assert_false((p1.state_machine.current_state as FighterJumpState).is_super_jump)


func test_up_after_input_window_is_normal_jump() -> void:
	await advance_frames(2)
	await _tap_down(3)
	await advance_frames(p1.data.super_jump_input_window + 2)
	_hold(UP)
	await advance_frames(2)

	assert_eq(state_of(p1), &"Jump")
	assert_false((p1.state_machine.current_state as FighterJumpState).is_super_jump)


func test_landing_while_holding_down_crouches() -> void:
	await advance_frames(2)
	_hold(UP)
	await advance_frames(p1.data.prejump_frames + 4)
	_hold(Vector2(0.0, 1.0))
	await _wait_for_state(&"Crouch", 90)

	assert_eq(state_of(p1), &"Crouch")


func test_attack_buttons_do_nothing_in_the_air() -> void:
	await advance_frames(2)
	_hold(UP)
	await advance_frames(p1.data.prejump_frames + 4)
	press(p1, MoveData.ButtonType.PUNCH)
	await advance_frames(4)

	assert_eq(state_of(p1), &"Jump")


func test_no_jump_without_floor() -> void:
	var falling := spawn_fighter("p1_", Vector2(200.0, -500.0), 1)
	falling.input_buffer.virtual_axis = UP
	await advance_frames(3)

	assert_ne(state_of(falling), &"Jump", "Cannot jump while falling")


## Holds down for frames, then returns the stick to neutral.
func _tap_down(frames: int) -> void:
	_hold(Vector2(0.0, 1.0))
	await advance_frames(frames)
	_hold(Vector2.ZERO)
	await advance_frames(1)


## Jumps up-forward, waits for landing, returns (distance, height).
func _jump_and_land(super_jump: bool) -> Vector2:
	var start := p1.global_position
	if super_jump:
		await _tap_down(3)
	_hold(UP_FORWARD)
	var peak := await _track_peak(10)
	_hold(Vector2.ZERO)
	peak = minf(peak, await _track_peak(80))
	assert_eq(state_of(p1), &"Idle", "Landed")
	return Vector2(p1.global_position.x - start.x, start.y - peak)


func _hold(axis: Vector2) -> void:
	p1.input_buffer.virtual_axis = axis


## Waits up to max_frames and returns the highest point (lowest y) reached.
func _track_peak(max_frames: int) -> float:
	var peak := p1.global_position.y
	for i in range(max_frames):
		await advance_frames(1)
		peak = minf(peak, p1.global_position.y)
	return peak


func _wait_for_state(state: StringName, max_frames: int) -> void:
	for i in range(max_frames):
		if state_of(p1) == state:
			return
		await advance_frames(1)
