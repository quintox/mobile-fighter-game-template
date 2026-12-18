extends GutTest

const CENTER := Vector2(200.0, 200.0)

var stick: VirtualThumbstick


func before_each() -> void:
	stick = VirtualThumbstick.new()
	stick.position = CENTER
	add_child_autofree(stick)


func after_each() -> void:
	stick.release()


func test_touch_in_center_activates_with_no_direction() -> void:
	assert_true(_touch(CENTER), "Touch is used by the stick")
	assert_true(stick.is_active())
	assert_eq(stick.get_axis(), Vector2.ZERO)
	assert_false(Input.is_action_pressed("p1_right"))


func test_drag_to_right_edge_presses_right_at_full_strength() -> void:
	_touch(CENTER)
	_drag(CENTER + Vector2(stick.radius, 0.0))

	assert_almost_eq(stick.get_axis().x, 1.0, 0.001)
	assert_almost_eq(Input.get_action_strength("p1_right"), 1.0, 0.001)
	assert_false(Input.is_action_pressed("p1_left"))


func test_drag_past_border_is_clamped() -> void:
	_touch(CENTER)
	_drag(CENTER + Vector2(0.0, stick.radius * 3.0))

	assert_almost_eq(stick.get_axis().length(), 1.0, 0.001)
	assert_almost_eq(Input.get_action_strength("p1_down"), 1.0, 0.001)


func test_small_move_inside_deadzone_gives_no_direction() -> void:
	_touch(CENTER)
	_drag(CENTER + Vector2(stick.radius * stick.deadzone * 0.5, 0.0))

	assert_eq(stick.get_axis(), Vector2.ZERO)
	assert_false(Input.is_action_pressed("p1_right"))


func test_diagonal_presses_both_directions() -> void:
	_touch(CENTER)
	_drag(CENTER + Vector2(-1.0, -1.0).normalized() * stick.radius)

	assert_true(Input.is_action_pressed("p1_left"), "Left is pressed")
	assert_true(Input.is_action_pressed("p1_up"), "Up is pressed")
	assert_false(Input.is_action_pressed("p1_right"))
	assert_false(Input.is_action_pressed("p1_down"))


func test_lifting_finger_releases_all_directions() -> void:
	_touch(CENTER)
	_drag(CENTER + Vector2(stick.radius, 0.0))
	_touch(CENTER + Vector2(stick.radius, 0.0), false)

	assert_false(stick.is_active())
	assert_eq(stick.get_axis(), Vector2.ZERO)
	assert_false(Input.is_action_pressed("p1_right"))


func test_touch_outside_area_is_ignored() -> void:
	var far := CENTER + Vector2(stick.radius * stick.touch_area_scale + 10.0, 0.0)
	assert_false(_touch(far), "Touch is not used by the stick")
	assert_false(stick.is_active())


func test_second_finger_does_not_move_the_stick() -> void:
	_touch(CENTER, true, 0)
	_drag(CENTER + Vector2(stick.radius, 0.0), 0)
	assert_false(_drag(CENTER + Vector2(-stick.radius, 0.0), 1), "Other finger is ignored")

	assert_almost_eq(stick.get_axis().x, 1.0, 0.001)


func test_input_buffer_reads_stick_as_relative_direction() -> void:
	var buffer := InputBuffer.new("p1_")
	_touch(CENTER)
	_drag(CENTER + Vector2(stick.radius, 0.0))

	buffer.update(1, 1)
	assert_eq(buffer.get_relative_direction(), MoveData.DirectionModifier.FORWARD, "Facing right")
	buffer.update(2, -1)
	assert_eq(buffer.get_relative_direction(), MoveData.DirectionModifier.BACK, "Facing left")

	_drag(CENTER + Vector2(0.0, -stick.radius))
	assert_eq(buffer.get_relative_direction(), MoveData.DirectionModifier.UP)
	_drag(CENTER + Vector2(0.0, stick.radius))
	assert_eq(buffer.get_relative_direction(), MoveData.DirectionModifier.DOWN)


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
