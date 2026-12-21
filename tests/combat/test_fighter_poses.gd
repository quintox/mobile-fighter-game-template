extends FighterTestCase

const DOWN := Vector2(0.0, 1.0)


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	assert_not_null(p2)


func test_fighter_is_drawn_as_a_stick_figure() -> void:
	await advance_frames(2)
	assert_not_null(p1.figure)
	assert_eq(p1.figure.pose, &"idle")
	assert_eq(p1.figure.color, p1.idle_color, "Idle color")


func test_figure_is_drawn_at_the_body_scale() -> void:
	assert_eq(p1.figure.size_scale, p1.data.body_scale)


func test_figure_mirrors_with_facing() -> void:
	await advance_frames(2)
	assert_eq(p1.figure.scale.x, 1.0, "P1 faces right")
	assert_eq(p2.figure.scale.x, -1.0, "P2 faces left")
	p1.set_facing(-1)
	assert_eq(p1.figure.scale.x, -1.0, "Mirrors when it turns")


func test_crouch_pose() -> void:
	p1.input_buffer.virtual_axis = DOWN
	await advance_frames(2)
	assert_eq(p1.figure.pose, &"crouch")


func test_jump_squats_then_tucks() -> void:
	p2.position.x = px(900.0)
	await advance_frames(2)
	p1.input_buffer.virtual_axis = Vector2(0.0, -1.0)
	await advance_frames(2)
	assert_eq(p1.figure.pose, &"crouch", "Pre-jump squat")
	await advance_frames(p1.data.prejump_frames)
	assert_eq(p1.figure.pose, &"jump", "Tucked in the air")


func test_attack_poses_follow_the_move() -> void:
	await advance_frames(2)
	press(p1, MoveData.ButtonType.PUNCH)
	await advance_frames(1)
	assert_eq(p1.figure.pose, &"punch")
	assert_eq(p2.figure.pose, &"idle")


func test_sweep_pose() -> void:
	p1.input_buffer.virtual_axis = DOWN
	await advance_frames(2)
	p1.input_buffer.record_action(MoveData.ButtonType.KICK, MoveData.DirectionModifier.DOWN)
	await advance_frames(1)
	assert_eq(p1.figure.pose, &"sweep")


func test_hit_and_knockdown_poses() -> void:
	await advance_frames(2)
	p2.hurtbox.receive_hit(p1.hitbox, p1.data.get_move_by_id(&"jab_1"), p1)
	assert_eq(p2.figure.pose, &"hitstun")

	await advance_frames(30)
	p2.hurtbox.receive_hit(p1.hitbox, p1.data.get_move_by_id(&"sweep"), p1)
	var state := p2.state_machine.current_state as FighterKnockdownState
	for i in range(60):
		if state.phase == FighterKnockdownState.Phase.DOWN:
			break
		await advance_frames(1)
	assert_eq(p2.figure.pose, &"knockdown", "Lying down")
	await advance_frames(p2.data.knockdown_frames)
	assert_eq(p2.figure.pose, &"getup")


func test_block_poses() -> void:
	p2.input_buffer.virtual_axis = Vector2(0.7, 0.7)
	await advance_frames(2)
	p2.hurtbox.receive_hit(p1.hitbox, p1.data.get_move_by_id(&"jab_1"), p1)
	assert_eq(p2.figure.pose, &"crouch_block")

	p2.input_buffer.virtual_axis = Vector2(1.0, 0.0)
	# Blockstun is paused during the block hitstop
	var jab := p1.data.get_move_by_id(&"jab_1")
	await advance_frames(p2.get_hitstop_frames(jab, true) + 1)
	assert_eq(state_of(p2), &"Blockstun")
	assert_eq(p2.figure.pose, &"block", "Stands up during blockstun")


func test_state_colors_still_apply() -> void:
	await advance_frames(2)
	press(p1, MoveData.ButtonType.PUNCH)
	await advance_frames(1)
	assert_ne(p1.figure.color, p1.idle_color, "Attack has its own color")


func test_training_stage_players_have_different_idle_colors() -> void:
	var stage: TrainingStage = load("res://scenes/training_stage.tscn").instantiate()
	add_child_autofree(stage)
	await advance_frames(2)

	assert_ne(stage.p1.idle_color, stage.p2.idle_color)
	assert_eq(stage.p2.figure.color, TrainingStage.P2_IDLE_COLOR, "P2 Idle is near-white")
	assert_eq(stage.p1.figure.color, stage.p1.idle_color)
