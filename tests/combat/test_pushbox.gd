extends FighterTestCase


func test_fighters_stop_with_bodies_touching() -> void:
	assert_not_null(arena_floor)
	p2.position.x = px(300.0)
	await wait_physics_frames(1)

	# Walk P1 forward into the standing P2 for 1 second
	p1.input_buffer.virtual_axis = Vector2(1.0, 0.0)
	await wait_physics_frames(60)

	var body_width := p1.data.standing_hurtbox_size.x
	var distance := absf(p2.global_position.x - p1.global_position.x)
	assert_eq(state_of(p1), &"Walk", "P1 is walking into P2")
	assert_gte(distance, body_width - 0.5, "Bodies do not overlap")
	assert_lte(distance, body_width + 1.0, "Bodies reached contact")
