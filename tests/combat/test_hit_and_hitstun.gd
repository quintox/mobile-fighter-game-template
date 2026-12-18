extends FighterTestCase


func test_jab_hits_and_puts_defender_in_hitstun() -> void:
	var initial_hp := p2.current_health
	await wait_physics_frames(1)

	press(p1, MoveData.ButtonType.PUNCH)
	# 8 frames: jab_1 passes its 4 startup frames and enters active frames
	await wait_physics_frames(8)

	assert_eq(state_of(p1), &"Attack", "P1 entered Attack on buffered Punch")
	assert_lt(p2.current_health, initial_hp, "P2 took damage from the overlapping hitbox")
	assert_eq(state_of(p2), &"Hitstun", "P2 entered Hitstun after the hit")
	assert_gt(p1.current_super, 0, "P1 gained Super meter on hit")
