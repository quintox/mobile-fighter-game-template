extends FighterTestCase

const BACK := Vector2(1.0, 0.0)  # P2 faces left, so back is right
const DOWN_BACK := Vector2(0.7, 0.7)

var jab: MoveData


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	jab = p1.data.get_move_by_id(&"jab_1")


func test_standing_block_stops_mid_hit() -> void:
	await _defend(BACK)
	var hp := p2.current_health
	var blocked := _hit(MoveData.HitLevel.MID)

	assert_true(blocked, "receive_hit reports the block")
	assert_eq(state_of(p2), &"Blockstun")
	assert_eq(p2.current_health, hp, "No damage on block")


func test_standing_block_stops_high_hit() -> void:
	await _defend(BACK)
	assert_true(_hit(MoveData.HitLevel.HIGH))


func test_low_hit_beats_standing_block() -> void:
	await _defend(BACK)
	var hp := p2.current_health
	assert_false(_hit(MoveData.HitLevel.LOW))

	assert_eq(state_of(p2), &"Hitstun")
	assert_lt(p2.current_health, hp)


func test_crouching_block_stops_low_and_mid_hits() -> void:
	await _defend(DOWN_BACK)
	assert_eq(state_of(p2), &"Crouch", "Down-back crouches")
	assert_true(_hit(MoveData.HitLevel.LOW), "Low is blocked")
	assert_true(p2.is_crouching, "Blockstun keeps the crouch")

	await _wait_until_free()
	assert_true(_hit(MoveData.HitLevel.MID), "Mid is blocked")


func test_high_hit_beats_crouching_block() -> void:
	await _defend(DOWN_BACK)
	assert_false(_hit(MoveData.HitLevel.HIGH))
	assert_eq(state_of(p2), &"Hitstun")


func test_no_block_without_holding_back() -> void:
	await _defend(Vector2.ZERO)
	assert_false(_hit(MoveData.HitLevel.MID))
	assert_eq(state_of(p2), &"Hitstun")


func test_holding_forward_does_not_block() -> void:
	await _defend(-BACK)
	assert_false(_hit(MoveData.HitLevel.MID))


func test_no_block_in_the_air() -> void:
	await _defend(Vector2(0.0, -1.0))
	await advance_frames(p2.data.prejump_frames + 3)
	p2.input_buffer.virtual_axis = BACK
	assert_false(p2.is_on_floor(), "P2 is airborne")

	assert_false(_hit(MoveData.HitLevel.MID))
	assert_eq(state_of(p2), &"Hitstun")


func test_no_block_while_attacking() -> void:
	await _defend(BACK)
	press(p2, MoveData.ButtonType.PUNCH)
	await advance_frames(1)
	assert_eq(state_of(p2), &"Attack")

	assert_false(_hit(MoveData.HitLevel.MID))


func test_blockstun_lasts_blockstun_frames_then_returns_to_idle() -> void:
	await _defend(BACK)
	_hit(MoveData.HitLevel.MID)
	p2.input_buffer.virtual_axis = Vector2.ZERO
	var frozen := p2.get_hitstop_frames(jab, true)

	await advance_frames(frozen + jab.blockstun_frames - 1)
	assert_eq(state_of(p2), &"Blockstun", "Still in blockstun on its last frame")
	await advance_frames(2)
	assert_eq(state_of(p2), &"Idle")


func test_blockstun_ends_in_crouch_while_holding_down_back() -> void:
	await _defend(DOWN_BACK)
	_hit(MoveData.HitLevel.LOW)
	await _wait_until_free()

	assert_eq(state_of(p2), &"Crouch")


func test_blocked_jab_gives_attacker_half_hitstop_and_no_meter() -> void:
	await _defend(BACK)
	press(p1, MoveData.ButtonType.PUNCH)
	# jab_1 is active from its 4th frame; stop as soon as it connects
	for i in range(12):
		await advance_frames(1)
		if state_of(p2) == &"Blockstun":
			break

	assert_eq(state_of(p2), &"Blockstun", "Real hitbox overlap is blocked")
	assert_eq(p1.hitstop_remaining, p1.get_hitstop_frames(jab, true), "Half hitstop")
	assert_eq(p1.current_super, 0, "No meter on block")


func test_default_special_hits_high() -> void:
	assert_eq(p1.data.get_move_by_id(&"dash_upper").hit_level, MoveData.HitLevel.HIGH)


## Sets P2's stick and lets its state follow.
func _defend(axis: Vector2) -> void:
	p2.input_buffer.virtual_axis = axis
	await advance_frames(2)


## Hits P2 with jab_1 at the given level, straight through the hurtbox.
func _hit(level: MoveData.HitLevel) -> bool:
	jab.hit_level = level
	return p2.hurtbox.receive_hit(p1.hitbox, jab, p1)


func _wait_until_free() -> void:
	for i in range(60):
		if state_of(p2) != &"Blockstun":
			return
		await advance_frames(1)
