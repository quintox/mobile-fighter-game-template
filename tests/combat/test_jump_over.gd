extends FighterTestCase

const UP_FORWARD := Vector2(0.7, -0.7)
const FLOOR_Y := 300.0


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	assert_not_null(p2)


func test_normal_jump_from_contact_crosses_over() -> void:
	await advance_frames(2)
	await _jump_and_land(false)

	assert_gt(p1.global_position.x, p2.global_position.x, "P1 landed on the other side")
	_assert_apart_on_floor()


## 155 base px apart: only the raised air pushbox lets this jump clear P2.
func test_normal_jump_from_far_crosses_over() -> void:
	p1.position.x = px(95.0)
	await advance_frames(2)
	await _jump_and_land(false)

	assert_gt(p1.global_position.x, p2.global_position.x, "P1 landed on the other side")
	_assert_apart_on_floor()


func test_super_jump_crosses_over() -> void:
	p1.position.x = px(120.0)
	await advance_frames(2)
	await _jump_and_land(true)

	assert_gt(p1.global_position.x, p2.global_position.x, "P1 landed on the other side")
	_assert_apart_on_floor()


func test_no_cross_over_a_fighter_flush_in_the_corner() -> void:
	await _jump_at_cornered_p2(0.0, false)
	assert_lt(p1.global_position.x, p2.global_position.x, "P1 lands in front")
	assert_almost_eq(p2.global_position.x, px(250.0), 0.5, "P2 keeps the corner")
	_assert_apart_on_floor()


func test_super_jump_does_not_cross_into_the_corner() -> void:
	await _jump_at_cornered_p2(0.0, true)
	assert_lt(p1.global_position.x, p2.global_position.x, "P1 lands in front")
	assert_almost_eq(p2.global_position.x, px(250.0), 0.5, "P2 keeps the corner")


func test_no_cross_when_the_gap_behind_is_too_small() -> void:
	await _jump_at_cornered_p2(20.0, false)
	assert_lt(p1.global_position.x, p2.global_position.x, "P1 lands in front")
	assert_almost_eq(p2.global_position.x, px(250.0), 0.5, "P2 is not pushed out of the corner")
	_assert_apart_on_floor()


func test_cross_when_there_is_room_behind() -> void:
	await _jump_at_cornered_p2(60.0, false)
	assert_gt(p1.global_position.x, p2.global_position.x, "P1 lands behind P2")
	assert_almost_eq(p2.global_position.x, px(250.0), 0.5, "P2 does not move")
	_assert_apart_on_floor()


func test_turns_around_in_the_air_after_crossing() -> void:
	await advance_frames(2)
	var turned_in_air := await _jump_over_and_watch_facing(false)

	assert_true(turned_in_air, "P1 faces left before landing")
	assert_eq(p1.facing_direction, -1, "Still facing P2 after landing")
	assert_eq(p2.facing_direction, 1, "P2 turned to face P1")


func test_does_not_turn_in_the_air_after_an_air_attack() -> void:
	await advance_frames(2)
	var turned_in_air := await _jump_over_and_watch_facing(true)

	assert_false(turned_in_air, "Keeps its direction in the air after attacking")
	assert_eq(p1.facing_direction, -1, "Turns around once it lands")


func test_air_attack_landing_in_crouch_turns_around() -> void:
	await advance_frames(2)
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(p1.data.prejump_frames + 2)
	p1.input_buffer.virtual_axis = Vector2(0.0, 1.0)
	press(p1, MoveData.ButtonType.KICK)
	for i in range(90):
		await advance_frames(1)
		if state_of(p1) == &"Crouch":
			break
	await advance_frames(1)

	assert_eq(state_of(p1), &"Crouch", "Landed holding down")
	assert_gt(p1.global_position.x, p2.global_position.x, "P1 crossed over")
	assert_eq(p1.facing_direction, -1, "Faces P2 while crouching")


func test_crouching_fighter_turns_when_jumped_over() -> void:
	p2.input_buffer.virtual_axis = Vector2(0.0, 1.0)
	await advance_frames(2)
	assert_eq(state_of(p2), &"Crouch")
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(p1.data.prejump_frames + 2)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	for i in range(90):
		await advance_frames(1)
		if state_of(p1) == &"Idle":
			break

	assert_gt(p1.global_position.x, p2.global_position.x, "P1 crossed over")
	assert_eq(state_of(p2), &"Crouch", "P2 still crouching")
	assert_eq(p2.facing_direction, 1, "P2 turned to face P1")


func test_blocked_corner_jump_does_not_turn_around() -> void:
	_spawn_wall_behind_p2(20.0)
	p1.position.x = px(100.0)
	await advance_frames(2)
	var turned := await _jump_over_and_watch_facing(false)

	assert_false(turned, "Never faced away from the cornered P2")
	assert_eq(p1.facing_direction, 1)


func test_jumping_fighter_never_stands_on_the_opponent() -> void:
	await advance_frames(2)
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(3)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	for i in range(80):
		await advance_frames(1)
		if p1.is_on_floor():
			break
	assert_almost_eq(p1.global_position.y, FLOOR_Y, 1.0, "Landed on the floor")


func test_landing_on_top_pushes_fighters_apart() -> void:
	var falling := spawn_fighter("p3_", Vector2(px(260.0), FLOOR_Y - px(150.0)), 1)
	for i in range(60):
		await advance_frames(1)
		if falling.is_on_floor():
			break
	await advance_frames(1)

	assert_almost_eq(falling.global_position.y, FLOOR_Y, 1.0, "On the floor, not on P2")
	var distance := absf(falling.global_position.x - p2.global_position.x)
	assert_gte(distance, p2.data.pushbox_size.x - 0.5, "Pushboxes no longer overlap")


func test_air_pushbox_is_raised() -> void:
	await advance_frames(2)
	var ground := p1.get_pushbox_rect()
	p1.input_buffer.virtual_axis = Vector2(0.0, -1.0)
	await advance_frames(p1.data.prejump_frames + 3)
	var air := p1.get_pushbox_rect()

	var height := FLOOR_Y - p1.global_position.y
	assert_almost_eq(ground.end.y, FLOOR_Y, 1.0, "Grounded pushbox starts at the feet")
	assert_almost_eq(
		air.end.y, FLOOR_Y - height - p1.data.air_pushbox_lift, 1.0, "Raised in the air"
	)


func test_walking_still_cannot_pass() -> void:
	await advance_frames(2)
	p1.input_buffer.virtual_axis = Vector2(1.0, 0.0)
	await advance_frames(60)
	assert_lt(p1.global_position.x, p2.global_position.x, "P1 stays in front")


func test_running_still_cannot_pass() -> void:
	p1.position.x = px(100.0)
	await advance_frames(2)
	for axis in [Vector2(1.0, 0.0), Vector2.ZERO, Vector2(1.0, 0.0)]:
		p1.input_buffer.virtual_axis = axis
		await advance_frames(2)
	await advance_frames(40)
	assert_eq(state_of(p1), &"Dash")
	assert_lt(p1.global_position.x, p2.global_position.x, "P1 stays in front")


## P2 at x 250 with a gap between its back and a wall; P1 jumps at it from 150 base px away.
func _jump_at_cornered_p2(gap: float, super_jump: bool) -> void:
	_spawn_wall_behind_p2(gap)
	p1.position.x = px(100.0)
	await advance_frames(2)
	await _jump_and_land(super_jump)


## Wall a base-size gap behind P2's back.
func _spawn_wall_behind_p2(gap: float) -> void:
	spawn_wall(p2.position.x + p2.data.pushbox_size.x * 0.5 + px(gap), 1)


## Forward jump from where P1 stands; returns true if P1 faced left while airborne.
func _jump_over_and_watch_facing(air_attack: bool) -> bool:
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(p1.data.prejump_frames + 2)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	if air_attack:
		press(p1, MoveData.ButtonType.KICK)
	var turned_in_air := false
	for i in range(90):
		await advance_frames(1)
		if not p1.is_on_floor() and p1.facing_direction == -1:
			turned_in_air = true
		if state_of(p1) == &"Idle":
			break
	await advance_frames(1)
	assert_eq(state_of(p1), &"Idle", "Landed")
	return turned_in_air


func _jump_and_land(super_jump: bool) -> void:
	if super_jump:
		p1.input_buffer.virtual_axis = Vector2(0.0, 1.0)
		await advance_frames(3)
		p1.input_buffer.virtual_axis = Vector2.ZERO
		await advance_frames(1)
	p1.input_buffer.virtual_axis = UP_FORWARD
	await advance_frames(p1.data.prejump_frames + 2)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	for i in range(90):
		await advance_frames(1)
		if state_of(p1) == &"Idle":
			break
	assert_eq(state_of(p1), &"Idle", "Landed")


func _assert_apart_on_floor() -> void:
	assert_almost_eq(p1.global_position.y, FLOOR_Y, 1.0, "On the floor")
	var distance := absf(p1.global_position.x - p2.global_position.x)
	assert_gte(distance, p1.data.pushbox_size.x - 0.5, "Pushboxes do not overlap")
