extends FighterTestCase

const DOWN := Vector2(0.0, 1.0)
const DOWN_BACK := Vector2(0.7, 0.7)  # P2 faces left, so back is right

var sweep: MoveData


func before_each() -> void:
	super.before_each()
	assert_not_null(arena_floor)
	assert_not_null(p1)
	assert_not_null(p2)
	sweep = p1.data.get_move_by_id(&"sweep")


func test_down_kick_is_a_low_knockdown_sweep() -> void:
	var move := p1.data.find_move(MoveData.ButtonType.KICK, MoveData.DirectionModifier.DOWN)
	assert_eq(move.move_id, &"sweep")
	assert_eq(move.hit_level, MoveData.HitLevel.LOW)
	assert_true(move.causes_knockdown)


func test_other_default_moves_do_not_knock_down() -> void:
	for move in p1.data.moves:
		if move.move_id != &"sweep":
			assert_false(move.causes_knockdown, "%s does not knock down" % move.move_id)


func test_knockdown_hit_deals_damage_and_knocks_down() -> void:
	await advance_frames(2)
	var hp := p2.current_health
	_hit(sweep)

	assert_eq(state_of(p2), &"Knockdown")
	assert_eq(p2.current_health, hp - sweep.damage)


func test_knockdown_falls_lies_down_and_gets_up() -> void:
	await advance_frames(2)
	_hit(sweep)
	var state := p2.state_machine.current_state as FighterKnockdownState

	assert_true(await _wait_for_phase(state, FighterKnockdownState.Phase.DOWN), "P2 lands")
	assert_true(p2.is_on_floor())

	await advance_frames(p2.data.knockdown_frames - 1)
	assert_eq(state.phase, FighterKnockdownState.Phase.DOWN, "Still lying down")
	await advance_frames(1)
	assert_eq(state.phase, FighterKnockdownState.Phase.GETTING_UP)

	await advance_frames(p2.data.wakeup_frames - 1)
	assert_eq(state_of(p2), &"Knockdown", "Still getting up")
	await advance_frames(1)
	assert_eq(state_of(p2), &"Idle")
	await advance_frames(1)
	assert_true(p2.hurtbox.monitorable, "Hurtbox is back after wake-up")


func test_knocked_down_fighter_cannot_be_hit() -> void:
	await advance_frames(2)
	_hit(sweep)
	await advance_frames(sweep.hitstop_frames + 20)
	var hp := p2.current_health

	_hit(p1.data.get_move_by_id(&"jab_1"))

	assert_eq(p2.current_health, hp, "No damage while down")
	assert_eq(state_of(p2), &"Knockdown")
	assert_false(p2.hurtbox.monitorable, "Hurtbox is off while down")


func test_wake_up_into_crouch_while_holding_down() -> void:
	await advance_frames(2)
	_hit(sweep)
	p2.input_buffer.virtual_axis = DOWN
	assert_true(await _wait_until_free(), "P2 gets up")
	assert_eq(state_of(p2), &"Crouch")


func test_crouch_block_stops_the_sweep() -> void:
	p2.input_buffer.virtual_axis = DOWN_BACK
	await advance_frames(2)
	var hp := p2.current_health

	assert_true(_hit(sweep), "Sweep is blocked")
	assert_eq(state_of(p2), &"Blockstun", "No knockdown on block")
	assert_eq(p2.current_health, hp)


func test_lethal_knockdown_hit_goes_to_ko() -> void:
	await advance_frames(2)
	p2.current_health = sweep.damage
	_hit(sweep)
	assert_eq(state_of(p2), &"KO")


func test_air_hit_resets_and_lands_on_feet() -> void:
	p2.input_buffer.virtual_axis = Vector2(0.0, -1.0)
	await advance_frames(p2.data.prejump_frames + 3)
	p2.input_buffer.virtual_axis = Vector2.ZERO
	assert_false(p2.is_on_floor(), "P2 is airborne")

	# Hitstun much shorter than the fall
	var quick := MoveData.new()
	quick.hitstop_frames = 0
	quick.hitstun_frames = 2
	_hit(quick)
	await advance_frames(quick.hitstun_frames + 1)
	assert_false(p2.is_on_floor(), "Still falling after hitstun_frames")
	assert_eq(state_of(p2), &"Hitstun", "Hitstun lasts until landing")

	assert_true(await _wait_until_free(), "P2 lands")
	assert_eq(state_of(p2), &"Idle", "Lands on its feet, no knockdown")


func test_sweep_from_crouch_knocks_down() -> void:
	p1.input_buffer.virtual_axis = DOWN
	await advance_frames(2)
	assert_eq(state_of(p1), &"Crouch")

	p1.input_buffer.record_action(MoveData.ButtonType.KICK, MoveData.DirectionModifier.DOWN)
	await advance_frames(sweep.startup_frames + 3)

	assert_eq(p1.current_move_id, &"sweep")
	assert_eq(state_of(p2), &"Knockdown", "Sweep hitbox reaches P2")


func _hit(move: MoveData) -> bool:
	return p2.hurtbox.receive_hit(p1.hitbox, move, p1)


func _wait_for_phase(state: FighterKnockdownState, phase: FighterKnockdownState.Phase) -> bool:
	for i in range(120):
		if state.phase == phase:
			return true
		await advance_frames(1)
	return false


func _wait_until_free() -> bool:
	for i in range(240):
		if state_of(p2) in [&"Idle", &"Crouch", &"Walk"]:
			return true
		await advance_frames(1)
	return false
