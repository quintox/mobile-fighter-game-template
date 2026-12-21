extends FighterTestCase

const BACK := Vector2(1.0, 0.0)  # P2 faces left, so back is right


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	assert_not_null(p2)


func test_hit_midscreen_pushes_only_the_defender() -> void:
	await advance_frames(2)
	var p1_x := p1.global_position.x
	var p2_x := p2.global_position.x
	await _jab_and_settle()

	assert_eq(state_of(p2), &"Idle", "Hit is over")
	assert_gt(p2.global_position.x, p2_x + 5.0, "Defender is pushed back")
	assert_almost_eq(p1.global_position.x, p1_x, 0.5, "Attacker stays")


func test_block_midscreen_pushes_only_the_defender() -> void:
	await advance_frames(2)
	var p1_x := p1.global_position.x
	var p2_x := p2.global_position.x
	p2.input_buffer.virtual_axis = BACK
	await _jab_and_settle(true)

	assert_gt(p2.global_position.x, p2_x, "Defender is pushed back on block")
	assert_almost_eq(p1.global_position.x, p1_x, 0.5, "Attacker stays")


func test_hit_at_wall_pushes_the_attacker() -> void:
	spawn_wall(_p2_edge_x() + 0.5, 1)
	await advance_frames(2)
	var p1_x := p1.global_position.x
	var p2_x := p2.global_position.x
	await _jab_and_settle()

	assert_almost_eq(p2.global_position.x, p2_x, 1.0, "Defender stays at the wall")
	assert_lt(p1.global_position.x, p1_x - 5.0, "Attacker is pushed back")


func test_block_at_wall_pushes_the_attacker() -> void:
	spawn_wall(_p2_edge_x() + 0.5, 1)
	p2.input_buffer.virtual_axis = BACK
	await advance_frames(2)
	var p1_x := p1.global_position.x
	await _jab_and_settle(true)

	assert_lt(p1.global_position.x, p1_x - 5.0, "Attacker is pushed back on block")


func test_attacker_pushback_is_about_the_defender_pushback() -> void:
	# Midscreen: how far the defender slides
	await advance_frames(2)
	var p2_x := p2.global_position.x
	await _jab_and_settle()
	var defender_slide := p2.global_position.x - p2_x

	# Same jab at a wall: the attacker takes the slide
	p2.position.x = px(250.0)
	p1.position.x = px(200.0)
	p2.velocity = Vector2.ZERO
	spawn_wall(_p2_edge_x() + 0.5, 1)
	await advance_frames(2)
	var p1_x := p1.global_position.x
	await _jab_and_settle()
	var attacker_slide := p1_x - p1.global_position.x

	assert_almost_eq(attacker_slide, defender_slide, 4.0, "Similar distance")


func test_no_transfer_after_the_stun_ends() -> void:
	spawn_wall(_p2_edge_x() + px(40.0), 1)
	await advance_frames(2)
	await _jab_and_settle()

	# P2 recovers, then walks back into the wall
	p2.input_buffer.virtual_axis = BACK
	await advance_frames(30)
	assert_eq(p1.wall_pushback, 0.0, "Walking into the wall does not push P1")


func test_fighter_stops_at_a_stage_wall() -> void:
	spawn_wall(px(100.0), -1)
	p1.input_buffer.virtual_axis = Vector2(-1.0, 0.0)
	await advance_frames(90)

	var half_width := p1.data.standing_hurtbox_size.x * 0.5
	assert_almost_eq(p1.global_position.x, px(100.0) + half_width, 1.0, "Body edge at the wall")


## Right edge of P2's body where it stands now.
func _p2_edge_x() -> float:
	return p2.position.x + p2.data.standing_hurtbox_size.x * 0.5


## P1 jabs P2, then waits until both are back in neutral.
func _jab_and_settle(blocking: bool = false) -> void:
	press(p1, MoveData.ButtonType.PUNCH)
	await advance_frames(8)
	assert_eq(state_of(p2), &"Blockstun" if blocking else &"Hitstun", "Jab connected")
	await advance_frames(40)
	p2.input_buffer.virtual_axis = Vector2.ZERO
	await advance_frames(1)
