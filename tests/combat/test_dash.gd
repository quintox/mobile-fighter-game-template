extends FighterTestCase

const FORWARD := Vector2(1.0, 0.0)
const BACK := Vector2(-1.0, 0.0)
const UP_FORWARD := Vector2(0.7, -0.7)


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	p2.position.x = px(900.0)


func test_double_tap_forward_runs_while_held() -> void:
	await _double_tap(FORWARD)
	assert_eq(state_of(p1), &"Dash")

	var x := p1.global_position.x
	await advance_frames(30)
	assert_eq(state_of(p1), &"Dash", "Still running while forward is held")
	var expected := p1.data.run_speed * 30.0 / 60.0
	assert_almost_eq(p1.global_position.x - x, expected, 3.0, "Moves at run_speed")


func test_run_is_faster_than_walk() -> void:
	assert_gt(p1.data.run_speed, p1.data.walk_forward_speed)


func test_holding_forward_without_double_tap_walks() -> void:
	await advance_frames(2)
	p1.input_buffer.virtual_axis = FORWARD
	await advance_frames(10)
	assert_eq(state_of(p1), &"Walk")


func test_releasing_forward_stops_the_run() -> void:
	await _double_tap(FORWARD)
	await advance_frames(10)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	await advance_frames(1)
	assert_eq(state_of(p1), &"Dash", "Stopping")

	await advance_frames(p1.data.run_stop_frames)
	assert_eq(state_of(p1), &"Idle", "Idle after run_stop_frames")
	assert_eq(p1.velocity.x, 0.0)


func test_up_during_run_is_a_super_jump() -> void:
	await _double_tap(FORWARD)
	await advance_frames(5)
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(1)

	assert_eq(state_of(p1), &"Jump")
	assert_true((p1.state_machine.current_state as FighterJumpState).is_super_jump)


func test_attack_during_run() -> void:
	await _double_tap(FORWARD)
	await advance_frames(5)
	press(p1, MoveData.ButtonType.PUNCH)
	await advance_frames(1)

	assert_eq(state_of(p1), &"Attack")
	assert_eq(p1.current_move_id, &"jab_1")


func test_double_tap_back_is_a_short_low_hop() -> void:
	await advance_frames(2)
	var start := p1.global_position
	await _double_tap(BACK)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	assert_eq(state_of(p1), &"Backdash")

	var peak := start.y
	for i in range(60):
		peak = minf(peak, p1.global_position.y)
		if p1.state_machine.current_state is FighterBackdashState:
			if (p1.state_machine.current_state as FighterBackdashState).is_landed:
				break
		await advance_frames(1)

	assert_lt(p1.global_position.x, start.x - 60.0, "Gains distance")
	assert_lt(peak, start.y - 5.0, "Leaves the ground")
	assert_gt(peak, start.y - px(40.0), "Stays low")
	assert_eq(state_of(p1), &"Backdash", "Landing recovery")

	await advance_frames(p1.data.backdash_recovery_frames)
	assert_eq(state_of(p1), &"Idle")


func test_backdash_start_cannot_be_hit() -> void:
	p2.position.x = px(250.0)
	await _double_tap(BACK)
	var hp := p1.current_health
	var jab := p2.data.get_move_by_id(&"jab_1")

	p1.hurtbox.receive_hit(p2.hitbox, jab, p2)
	assert_eq(p1.current_health, hp, "Invincible start")
	assert_false(p1.hurtbox.monitorable, "Hurtbox is off")

	await advance_frames(p1.data.backdash_invincible_frames)
	p1.hurtbox.receive_hit(p2.hitbox, jab, p2)
	assert_lt(p1.current_health, hp, "Can be hit after the invincible frames")


func test_backdash_cannot_block() -> void:
	p2.position.x = px(250.0)
	await _double_tap(BACK)
	p1.input_buffer.virtual_axis = BACK
	await advance_frames(p1.data.backdash_invincible_frames)
	var jab := p2.data.get_move_by_id(&"jab_1")

	assert_false(p1.hurtbox.receive_hit(p2.hitbox, jab, p2), "Not blocked")
	assert_eq(state_of(p1), &"Hitstun")


## Tap, release, press again and hold: the state changes on the frame after the second press.
func _double_tap(axis: Vector2) -> void:
	await advance_frames(2)
	p1.input_buffer.virtual_axis = axis
	await advance_frames(2)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	await advance_frames(2)
	p1.input_buffer.virtual_axis = axis
	await advance_frames(1)
