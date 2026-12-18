extends FighterTestCase

const DOWN := Vector2(0.0, 1.0)


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)


func test_holding_down_enters_crouch_with_crouching_hurtbox() -> void:
	await _hold(p1, DOWN, 2)

	assert_eq(state_of(p1), &"Crouch")
	assert_true(p1.is_crouching)
	assert_eq(p1.hurtbox.get_size(), p1.data.crouching_hurtbox_size)


func test_down_forward_crouches_without_moving() -> void:
	await wait_physics_frames(1)
	var start_x := p1.global_position.x
	await _hold(p1, Vector2(1.0, 1.0).normalized(), 20)

	assert_eq(state_of(p1), &"Crouch")
	assert_almost_eq(p1.global_position.x, start_x, 0.5, "P1 does not walk while crouching")


func test_releasing_down_stands_up_with_standing_hurtbox() -> void:
	await _hold(p1, DOWN, 2)
	await _hold(p1, Vector2.ZERO, 2)

	assert_eq(state_of(p1), &"Idle")
	assert_false(p1.is_crouching)
	assert_eq(p1.hurtbox.get_size(), p1.data.standing_hurtbox_size)


func test_releasing_down_while_holding_forward_walks() -> void:
	await _hold(p1, DOWN, 2)
	await _hold(p1, Vector2(1.0, 0.0), 2)

	assert_eq(state_of(p1), &"Walk")
	assert_false(p1.is_crouching)


func test_crouching_attack_keeps_crouch_and_returns_to_crouch() -> void:
	await _hold(p1, DOWN, 2)
	p1.input_buffer.record_action(MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.DOWN)
	await wait_physics_frames(2)

	assert_eq(state_of(p1), &"Attack")
	assert_true(p1.is_crouching, "Hurtbox stays crouched during the attack")

	var jab := p1.data.get_move_by_id(&"jab_1")
	await wait_physics_frames(jab.get_total_frames() + 2)
	assert_eq(state_of(p1), &"Crouch", "Back in Crouch while down is held")


func test_crouching_fighter_returns_to_crouch_after_hitstun() -> void:
	await _hold(p2, DOWN, 2)
	press(p1, MoveData.ButtonType.PUNCH)
	await wait_physics_frames(8)
	assert_eq(state_of(p2), &"Hitstun", "Jab hits the crouching fighter")

	var jab := p1.data.get_move_by_id(&"jab_1")
	await wait_physics_frames(jab.hitstop_frames + jab.hitstun_frames + 2)
	assert_eq(state_of(p2), &"Crouch")


func _hold(fighter: Fighter, axis: Vector2, frames: int) -> void:
	fighter.input_buffer.virtual_axis = axis
	await wait_physics_frames(frames)
