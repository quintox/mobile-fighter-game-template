extends GutTest

const CENTER := Vector2(300.0, 300.0)

var button: VirtualButton


func before_each() -> void:
	button = VirtualButton.new()
	button.action = "p1_punch"
	button.position = CENTER
	add_child_autofree(button)


func after_each() -> void:
	button.release()
	# Let the just-pressed state clear so it does not leak into other tests
	await wait_process_frames(2)


func test_touch_on_button_presses_action() -> void:
	assert_true(_touch(CENTER), "Touch is used by the button")
	assert_true(button.is_pressed())
	assert_true(Input.is_action_pressed("p1_punch"))


func test_lifting_finger_releases_action() -> void:
	_touch(CENTER)
	_touch(CENTER, false)

	assert_false(button.is_pressed())
	assert_false(Input.is_action_pressed("p1_punch"))


func test_touch_outside_is_ignored() -> void:
	assert_false(_touch(CENTER + Vector2(button.radius + 5.0, 0.0)), "Touch is not used")
	assert_false(button.is_pressed())


func test_sliding_on_and_off_presses_and_releases() -> void:
	var outside := CENTER + Vector2(button.radius * 2.0, 0.0)
	_touch(outside)
	assert_true(_drag(CENTER), "Sliding on presses")
	assert_true(Input.is_action_pressed("p1_punch"))

	assert_true(_drag(outside), "Sliding off releases")
	assert_false(Input.is_action_pressed("p1_punch"))


func test_stays_pressed_until_last_finger_lifts() -> void:
	_touch(CENTER, true, 0)
	_touch(CENTER, true, 1)
	_touch(CENTER, false, 0)
	assert_true(Input.is_action_pressed("p1_punch"), "Second finger still holds it")

	_touch(CENTER, false, 1)
	assert_false(Input.is_action_pressed("p1_punch"))


func test_opacity_sets_modulate_alpha() -> void:
	assert_almost_eq(button.modulate.a, 0.85, 0.001)
	button.opacity = 0.5
	assert_almost_eq(button.modulate.a, 0.5, 0.001)


func _touch(pos: Vector2, pressed: bool = true, index: int = 0) -> bool:
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.pressed = pressed
	event.index = index
	return button.handle_event(event)


func _drag(pos: Vector2, index: int = 0) -> bool:
	var event := InputEventScreenDrag.new()
	event.position = pos
	event.index = index
	return button.handle_event(event)
