extends GutTest

## FighterData.copy_for_fighter() sizes a fighter by body_scale.

const SCALE := 2.0

var base: FighterData


func before_each() -> void:
	base = FighterData.new()
	var move := MoveData.new()
	move.hitbox_offset = Vector2(40.0, -30.0)
	move.hitbox_size = Vector2(50.0, 20.0)
	move.knockback_velocity = Vector2(200.0, -100.0)
	base.moves = [move]
	base.body_scale = SCALE


func test_copy_scales_the_body_and_boxes() -> void:
	var copy := base.copy_for_fighter()
	assert_eq(copy.standing_hurtbox_size, base.standing_hurtbox_size * SCALE)
	assert_eq(copy.crouching_hurtbox_size, base.crouching_hurtbox_size * SCALE)
	assert_eq(copy.pushbox_size, base.pushbox_size * SCALE)
	assert_eq(copy.air_pushbox_lift, base.air_pushbox_lift * SCALE)
	assert_eq(copy.moves[0].hitbox_offset, base.moves[0].hitbox_offset * SCALE)
	assert_eq(copy.moves[0].hitbox_size, base.moves[0].hitbox_size * SCALE)


func test_copy_scales_jumps_and_launches_with_gravity() -> void:
	var copy := base.copy_for_fighter()
	assert_eq(copy.jump_velocity, base.jump_velocity * SCALE)
	assert_eq(copy.jump_horizontal_speed, base.jump_horizontal_speed * SCALE)
	assert_eq(copy.backdash_jump_velocity, base.backdash_jump_velocity * SCALE)
	assert_eq(copy.gravity, base.gravity * SCALE)
	assert_eq(copy.moves[0].knockback_velocity, Vector2(200.0, -100.0 * SCALE), "Only y")


func test_copy_keeps_ground_speeds() -> void:
	var copy := base.copy_for_fighter()
	assert_eq(copy.walk_forward_speed, base.walk_forward_speed)
	assert_eq(copy.walk_backward_speed, base.walk_backward_speed)
	assert_eq(copy.run_speed, base.run_speed)
	assert_eq(copy.backdash_speed, base.backdash_speed)


func test_copy_of_a_copy_is_not_scaled_again() -> void:
	var once := base.copy_for_fighter()
	var twice := once.copy_for_fighter()
	assert_eq(twice.standing_hurtbox_size, once.standing_hurtbox_size)
	assert_eq(twice.moves[0].hitbox_size, once.moves[0].hitbox_size)
	assert_eq(twice.gravity, once.gravity)


func test_copy_leaves_the_source_unchanged() -> void:
	var size := base.standing_hurtbox_size
	var hitbox := base.moves[0].hitbox_size
	base.copy_for_fighter()
	assert_eq(base.standing_hurtbox_size, size)
	assert_eq(base.moves[0].hitbox_size, hitbox)
