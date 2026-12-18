extends FighterTestCase

var ko_events: int = 0


func before_each() -> void:
	super.before_each()
	ko_events = 0


func test_lethal_jab_puts_defender_in_ko() -> void:
	await _land_lethal_jab()

	assert_eq(p2.current_health, 0, "P2 reached 0 HP")
	assert_eq(state_of(p2), &"KO", "P2 entered KO at 0 HP")
	assert_eq(ko_events, 1, "defeated emitted once")


func test_hits_after_ko_are_ignored() -> void:
	await _land_lethal_jab()

	var jab := p1.data.get_move_by_id(&"jab_1")
	for i in range(3):
		p2.hurtbox.receive_hit(p1.hitbox, jab, p1)

	assert_eq(ko_events, 1, "defeated is not emitted again")
	assert_eq(p2.current_health, 0, "HP does not change")
	assert_false(p2.hurtbox.monitorable, "Hurtbox is disabled")


func test_input_after_ko_is_ignored() -> void:
	await _land_lethal_jab()

	await wait_physics_frames(40)
	press(p2, MoveData.ButtonType.PUNCH)
	await wait_physics_frames(4)

	assert_eq(state_of(p2), &"KO", "P2 stays in KO 40+ frames later")


func _land_lethal_jab() -> void:
	p2.defeated.connect(func(_f: Fighter) -> void: ko_events += 1)
	# One jab_1 (40 damage) is lethal
	p2.current_health = 40
	await wait_physics_frames(1)

	press(p1, MoveData.ButtonType.PUNCH)
	await wait_physics_frames(8)
