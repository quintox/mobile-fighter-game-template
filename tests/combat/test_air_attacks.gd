extends FighterTestCase

const UP := Vector2(0.0, -1.0)
const UP_FORWARD := Vector2(0.7, -0.7)
const DOWN_BACK := Vector2(0.7, 0.7)  # P2 faces left, so back is right


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)


func test_air_buttons_resolve_only_to_air_moves() -> void:
	var data := p1.data
	var any := MoveData.DirectionModifier.NEUTRAL
	var down := MoveData.DirectionModifier.DOWN
	assert_eq(data.find_move(MoveData.ButtonType.PUNCH, any, &"", true).move_id, &"air_punch")
	assert_eq(data.find_move(MoveData.ButtonType.KICK, down, &"", true).move_id, &"air_kick")
	assert_eq(data.find_move(MoveData.ButtonType.PUNCH, any).move_id, &"jab_1", "Ground jab")
	assert_eq(data.find_move(MoveData.ButtonType.KICK, down).move_id, &"sweep", "Ground sweep")


func test_air_moves_hit_high_and_do_not_cancel() -> void:
	for move in p1.data.moves:
		if move.is_air_move:
			assert_eq(move.hit_level, MoveData.HitLevel.HIGH, "%s hits high" % move.move_id)
			assert_false(move.can_cancel_into_special)
			assert_eq(move.next_combo_move_id, &"")


func test_punch_in_the_air_is_air_punch() -> void:
	await _air_attack(MoveData.ButtonType.PUNCH)
	assert_eq(p1.current_move_id, &"air_punch")


func test_kick_in_the_air_is_air_kick() -> void:
	await _air_attack(MoveData.ButtonType.KICK)
	assert_eq(p1.current_move_id, &"air_kick")


func test_special_in_the_air_is_air_special() -> void:
	await _air_attack(MoveData.ButtonType.SPECIAL)
	assert_eq(p1.current_move_id, &"air_special")


func test_air_attack_keeps_the_jump_arc() -> void:
	p2.position.x = px(900.0)
	await advance_frames(2)
	_jump(UP_FORWARD)
	await advance_frames(p1.data.prejump_frames + 3)
	var x := p1.global_position.x
	press(p1, MoveData.ButtonType.KICK)
	await advance_frames(6)

	assert_eq(state_of(p1), &"Attack")
	assert_gt(p1.global_position.x, x + 10.0, "Still moving forward")


func test_only_one_air_attack_per_jump() -> void:
	await _air_attack(MoveData.ButtonType.PUNCH)
	var punch := p1.data.get_move_by_id(&"air_punch")
	await advance_frames(punch.get_total_frames() + 1)
	assert_false(p1.is_on_floor(), "Air punch ends before landing")
	assert_eq(state_of(p1), &"Jump", "Falls after the air attack")

	press(p1, MoveData.ButtonType.KICK)
	await advance_frames(3)
	assert_eq(state_of(p1), &"Jump", "No second air attack")

	assert_true(await _wait_for_state(&"Idle", 60), "Lands in Idle")


func test_landing_ends_an_air_attack() -> void:
	await advance_frames(2)
	_jump(UP)
	await advance_frames(p1.data.prejump_frames + 30)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	press(p1, MoveData.ButtonType.SPECIAL)
	await advance_frames(3)
	assert_eq(p1.current_move_id, &"air_special", "Late air special")

	for i in range(30):
		if p1.is_on_floor():
			break
		await advance_frames(1)
	assert_true(p1.is_on_floor(), "P1 landed")
	assert_eq(p1.current_move_id, &"air_special", "Landed during the air special")

	await advance_frames(2)
	assert_eq(state_of(p1), &"Idle", "Landing ends it early")
	assert_false(p1.hitbox.monitoring, "Hitbox is off after landing")


func test_air_attack_beats_crouching_block() -> void:
	p2.input_buffer.virtual_axis = DOWN_BACK
	await advance_frames(2)
	var air_kick := p1.data.get_move_by_id(&"air_kick")

	assert_false(p2.hurtbox.receive_hit(p1.hitbox, air_kick, p1), "Not blocked")
	assert_eq(state_of(p2), &"Hitstun")


func test_standing_block_stops_air_attack() -> void:
	p2.input_buffer.virtual_axis = Vector2(1.0, 0.0)
	await advance_frames(2)
	var air_kick := p1.data.get_move_by_id(&"air_kick")

	assert_true(p2.hurtbox.receive_hit(p1.hitbox, air_kick, p1), "Blocked")
	assert_eq(state_of(p2), &"Blockstun")


func test_jumping_kick_hits_a_crouch_blocking_opponent() -> void:
	p2.input_buffer.virtual_axis = DOWN_BACK
	await _air_attack(MoveData.ButtonType.KICK)
	var hp := p2.current_health
	var air_kick := p1.data.get_move_by_id(&"air_kick")
	await advance_frames(air_kick.startup_frames + air_kick.active_frames)

	assert_lt(p2.current_health, hp, "Air kick hitbox reaches the crouching P2")
	assert_eq(state_of(p2), &"Hitstun")


## Neutral jump, then press the button once P1 is in the air.
func _air_attack(button: MoveData.ButtonType) -> void:
	await advance_frames(2)
	_jump(UP)
	await advance_frames(p1.data.prejump_frames + 3)
	p1.input_buffer.virtual_axis = Vector2.ZERO
	assert_false(p1.is_on_floor(), "P1 is airborne")
	press(p1, button)
	await advance_frames(1)
	assert_eq(state_of(p1), &"Attack", "Air attack started")


func _jump(axis: Vector2) -> void:
	p1.input_buffer.virtual_axis = axis


func _wait_for_state(state: StringName, max_frames: int) -> bool:
	for i in range(max_frames):
		if state_of(p1) == state:
			return true
		await advance_frames(1)
	return false
