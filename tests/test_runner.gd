extends SceneTree

## Headless CLI test runner for MoveData, FighterData, InputBuffer, and live Fighter combat.
## Run with: godot --headless -s res://tests/test_runner.gd

var _failures: int = 0


func _init() -> void:
	print("=== Running Mobile Fighter Core & Combat Tests ===")
	_test_move_frame_calculations()
	_test_fighter_move_resolution_and_autocombo()
	_test_input_buffer_window_expiration()
	await _test_fighter_combat_hit_and_hitstun()
	await _test_fighters_stop_with_bodies_touching()
	await _test_defeated_fighter_stays_knocked_out()

	if _failures > 0:
		printerr("FAILED: %d assertion(s) failed." % _failures)
		quit(1)
	else:
		print("PASS: All core combat schema, input buffer, and simulation tests passed.")
		quit(0)


func _assert_true(condition: bool, message: String) -> void:
	if not condition:
		printerr("  [FAIL] " + message)
		_failures += 1
	else:
		print("  [OK]   " + message)


func _test_move_frame_calculations() -> void:
	var jab := MoveData.new()
	jab.move_id = &"jab"
	jab.startup_frames = 4
	jab.active_frames = 3
	jab.recovery_frames = 8

	_assert_true(
		jab.get_total_frames() == 15, "Total frames equals startup + active + recovery (15)"
	)
	_assert_true(not jab.is_active_on_frame(3), "Frame 3 is still in startup")
	_assert_true(jab.is_active_on_frame(4), "Frame 4 is active")
	_assert_true(jab.is_active_on_frame(6), "Frame 6 is active")
	_assert_true(not jab.is_active_on_frame(7), "Frame 7 has entered recovery")


func _test_fighter_move_resolution_and_autocombo() -> void:
	var jab1 := MoveData.new()
	jab1.move_id = &"jab_1"
	jab1.button = MoveData.ButtonType.PUNCH
	jab1.direction = MoveData.DirectionModifier.NEUTRAL
	jab1.next_combo_move_id = &"jab_2"

	var jab2 := MoveData.new()
	jab2.move_id = &"jab_2"
	jab2.button = MoveData.ButtonType.PUNCH
	jab2.direction = MoveData.DirectionModifier.NEUTRAL

	var dash_sp := MoveData.new()
	dash_sp.move_id = &"forward_sp"
	dash_sp.button = MoveData.ButtonType.SPECIAL
	dash_sp.direction = MoveData.DirectionModifier.FORWARD

	var fighter := FighterData.new()
	fighter.moves = [jab1, jab2, dash_sp]

	var first := fighter.find_move(MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)
	_assert_true(first != null and first.move_id == &"jab_1", "Neutral P resolves to jab_1")

	var second := fighter.find_move(
		MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL, &"jab_1"
	)
	_assert_true(
		second != null and second.move_id == &"jab_2",
		"Follow-up P during jab_1 resolves auto-combo to jab_2"
	)

	var sp := fighter.find_move(MoveData.ButtonType.SPECIAL, MoveData.DirectionModifier.FORWARD)
	_assert_true(sp != null and sp.move_id == &"forward_sp", "Forward + SP resolves to forward_sp")


func _test_input_buffer_window_expiration() -> void:
	var buf := InputBuffer.new("p1_")
	buf.update(10, 1)
	buf.record_action(MoveData.ButtonType.KICK, MoveData.DirectionModifier.NEUTRAL, 10)

	buf.update(16, 1)
	_assert_true(buf.peek_latest() != null, "Buffered Kick remains valid 6 frames later")

	buf.update(20, 1)
	_assert_true(buf.peek_latest() == null, "Buffered Kick expires after 8-frame window")


func _test_fighter_combat_hit_and_hitstun() -> void:
	var p1 := Fighter.new()
	p1.player_prefix = "p1_"
	p1.position = Vector2(200.0, 300.0)
	p1.facing_direction = 1

	var p2 := Fighter.new()
	p2.is_ai_controlled = true
	p2.player_prefix = "p2_"
	p2.position = Vector2(250.0, 300.0)
	p2.facing_direction = -1

	root.add_child(p1)
	root.add_child(p2)
	await physics_frame

	var initial_hp := p2.current_health
	p1.input_buffer.record_action(MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)

	# Step 8 physics frames so jab_1 passes startup (4 frames) and enters active hitbox frames
	for i in range(8):
		await physics_frame

	_assert_true(
		p1.state_machine.current_state.name == &"Attack",
		"P1 transitioned into Attack state on buffered Punch"
	)
	_assert_true(
		p2.current_health < initial_hp,
		(
			"P2 took damage (%d -> %d) when P1 hitbox overlapped Hurtbox"
			% [initial_hp, p2.current_health]
		)
	)
	_assert_true(
		p2.state_machine.current_state.name == &"Hitstun",
		"P2 transitioned into Hitstun state after taking hit"
	)
	_assert_true(
		p1.current_super > 0, "P1 gained Super meter (%d) on successful hit" % p1.current_super
	)

	p1.queue_free()
	p2.queue_free()
	await physics_frame


func _test_fighters_stop_with_bodies_touching() -> void:
	var floor_body := StaticBody2D.new()
	floor_body.position = Vector2(400.0, 325.0)
	var floor_shape := CollisionShape2D.new()
	var floor_rect := RectangleShape2D.new()
	floor_rect.size = Vector2(1000.0, 50.0)
	floor_shape.shape = floor_rect
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)

	var p1 := Fighter.new()
	p1.is_ai_controlled = true
	p1.position = Vector2(200.0, 300.0)
	p1.facing_direction = 1

	var p2 := Fighter.new()
	p2.is_ai_controlled = true
	p2.player_prefix = "p2_"
	p2.position = Vector2(300.0, 300.0)
	p2.facing_direction = -1

	root.add_child(p1)
	root.add_child(p2)
	await physics_frame

	# Walk P1 forward into the standing P2 for 1 second
	p1.input_buffer.virtual_axis = Vector2(1.0, 0.0)
	for i in range(60):
		await physics_frame

	var body_width := p1.data.standing_hurtbox_size.x
	var distance := absf(p2.global_position.x - p1.global_position.x)
	_assert_true(p1.state_machine.current_state.name == &"Walk", "P1 is walking into P2")
	_assert_true(
		distance >= body_width - 0.5,
		(
			"Fighters stop with bodies touching, not overlapping (distance %.1f, body width %.1f)"
			% [distance, body_width]
		)
	)
	_assert_true(
		distance <= body_width + 1.0, "Fighters reached contact (distance %.1f)" % distance
	)

	p1.queue_free()
	p2.queue_free()
	floor_body.queue_free()
	await physics_frame


func _test_defeated_fighter_stays_knocked_out() -> void:
	var p1 := Fighter.new()
	p1.is_ai_controlled = true
	p1.position = Vector2(200.0, 300.0)
	p1.facing_direction = 1

	var p2 := Fighter.new()
	p2.is_ai_controlled = true
	p2.player_prefix = "p2_"
	p2.position = Vector2(250.0, 300.0)
	p2.facing_direction = -1

	root.add_child(p1)
	root.add_child(p2)
	await physics_frame

	var ko_events: Array[int] = [0]
	p2.defeated.connect(func(_f: Fighter) -> void: ko_events[0] += 1)

	# One jab_1 (40 damage) is lethal
	p2.current_health = 40
	p1.input_buffer.record_action(MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)
	for i in range(8):
		await physics_frame

	_assert_true(p2.current_health == 0, "P2 reached 0 HP from the lethal jab")
	_assert_true(
		p2.state_machine.current_state.name == &"KO",
		"P2 entered KO state at 0 HP (state %s)" % p2.state_machine.current_state.name
	)
	_assert_true(ko_events[0] == 1, "defeated emitted once on K.O.")

	# Extra hits after the K.O. are ignored
	var jab := p1.data.get_move_by_id(&"jab_1")
	for i in range(3):
		p2.hurtbox.receive_hit(p1.hitbox, jab, p1)
	_assert_true(
		ko_events[0] == 1,
		"Extra hits after K.O. do not emit defeated again (emits %d)" % ko_events[0]
	)
	_assert_true(p2.current_health == 0, "Extra hits after K.O. do not change HP")
	_assert_true(not p2.hurtbox.monitorable, "P2 hurtbox is disabled after K.O.")

	# Input after the K.O. is ignored
	for i in range(40):
		await physics_frame
	p2.input_buffer.record_action(MoveData.ButtonType.PUNCH, MoveData.DirectionModifier.NEUTRAL)
	for i in range(4):
		await physics_frame
	_assert_true(
		p2.state_machine.current_state.name == &"KO",
		(
			"P2 stays in KO and ignores input 40+ frames later (state %s)"
			% p2.state_machine.current_state.name
		)
	)

	p1.queue_free()
	p2.queue_free()
	await physics_frame
