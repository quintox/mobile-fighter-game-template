extends GutTest

## Floating mode and flick-to-dash of VirtualThumbstick.

const CENTER := Vector2(200.0, 200.0)

var stick: VirtualThumbstick


func before_each() -> void:
	stick = VirtualThumbstick.new()
	stick.position = CENTER
	add_child_autofree(stick)


func after_each() -> void:
	stick.release()
	# Let dash presses end and just-pressed states clear so they do not leak into other tests
	await wait_physics_frames(3)


func test_floating_stick_is_hidden_until_touched() -> void:
	stick.floating = true
	assert_false(stick.visible, "Hidden before a touch")

	var left := _left_half_point()
	assert_true(_touch(left), "Touch in the left half is used")
	assert_true(stick.visible, "Shown on touch")
	assert_eq(stick.global_position, left, "Centered on the first touch")
	assert_eq(stick.get_axis(), Vector2.ZERO)

	_touch(left, false)
	assert_false(stick.visible, "Hidden after the finger lifts")


func test_floating_stick_reads_drag_from_first_touch() -> void:
	stick.floating = true
	var left := _left_half_point()
	_touch(left)
	_drag(left + Vector2(stick.radius, 0.0))

	assert_almost_eq(Input.get_action_strength("p1_right"), 1.0, 0.001)


func test_floating_stick_ignores_right_half() -> void:
	stick.floating = true
	var screen := stick.get_viewport_rect()
	var right := screen.position + screen.size * Vector2(0.75, 0.5)

	assert_false(_touch(right), "Touch in the right half is not used")
	assert_false(stick.visible)


func test_quick_swipe_right_presses_dash_right() -> void:
	_flick(Vector2(stick.radius, 0.0))
	assert_true(Input.is_action_pressed("p1_dash_right"))
	assert_false(Input.is_action_pressed("p1_dash_left"))


func test_quick_swipe_left_presses_dash_left() -> void:
	_flick(Vector2(-stick.radius, 0.0))
	assert_true(Input.is_action_pressed("p1_dash_left"))


func test_slow_swipe_is_not_a_flick() -> void:
	_touch(CENTER)
	stick._process(stick.flick_max_time + 0.05)
	_touch(CENTER + Vector2(stick.radius, 0.0), false)
	assert_false(Input.is_action_pressed("p1_dash_right"))


func test_short_swipe_is_not_a_flick() -> void:
	_flick(Vector2(stick.radius * stick.flick_min_distance * 0.5, 0.0))
	assert_false(Input.is_action_pressed("p1_dash_right"))


func test_steep_swipe_is_not_a_flick() -> void:
	_flick(Vector2(stick.radius, stick.radius))
	assert_false(Input.is_action_pressed("p1_dash_right"))


func test_dash_action_is_released_after_a_physics_frame() -> void:
	_flick(Vector2(stick.radius, 0.0))
	await wait_physics_frames(3)
	assert_false(Input.is_action_pressed("p1_dash_right"))


func test_flick_reads_as_double_tap_for_facing() -> void:
	var buffer := InputBuffer.new("p1_")
	_flick(Vector2(stick.radius, 0.0))
	buffer.update(1, 1)
	assert_eq(buffer.consume_double_tap(12), MoveData.DirectionModifier.FORWARD, "Facing right")
	assert_eq(buffer.consume_double_tap(12), MoveData.DirectionModifier.NEUTRAL, "Consumed")

	# Flick outside a physics step, as _input does: a press made in one is not just pressed
	await wait_physics_frames(3)
	await wait_process_frames(1)
	_flick(Vector2(stick.radius, 0.0))
	buffer.update(2, -1)
	assert_eq(buffer.consume_double_tap(12), MoveData.DirectionModifier.BACK, "Facing left")


func _flick(travel: Vector2) -> void:
	_touch(CENTER)
	_drag(CENTER + travel)
	_touch(CENTER + travel, false)


func _left_half_point() -> Vector2:
	var screen := stick.get_viewport_rect()
	return screen.position + screen.size * Vector2(0.25, 0.5)


func _touch(pos: Vector2, pressed: bool = true, index: int = 0) -> bool:
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.pressed = pressed
	event.index = index
	return stick.handle_event(event)


func _drag(pos: Vector2, index: int = 0) -> bool:
	var event := InputEventScreenDrag.new()
	event.position = pos
	event.index = index
	return stick.handle_event(event)
