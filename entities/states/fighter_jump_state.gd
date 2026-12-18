class_name FighterJumpState
extends State

## Pre-jump on the ground, then a fixed arc. A down tap just before up gives a super jump:
## same height, more horizontal distance. A jump from a run ({"super": true}) is also a
## super jump. The direction is read at take-off.
## One air attack per jump. With {"falling": true} the fighter is already airborne
## and its air attack is used up (after an air attack ends in the air).

var is_airborne: bool = false
var is_super_jump: bool = false
var jump_direction: int = 0
var has_attacked: bool = false
var _airborne_frames: int = 0


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	is_airborne = false
	jump_direction = 0
	has_attacked = false
	_airborne_frames = 0
	var fighter := actor as Fighter
	if not fighter:
		return

	if _msg.get("falling", false):
		is_airborne = true
		has_attacked = true
		# Already in the air: no take-off frame to skip
		_airborne_frames = 1
		fighter.set_pose(&"jump")
		return

	# Decide now: the down tap must come right before up was pressed
	is_super_jump = _msg.get("super", false) or fighter.wants_super_jump()
	fighter.velocity.x = 0.0
	fighter.set_crouching(false)
	fighter.set_body_color(Color(0.95, 0.55, 0.85) if is_super_jump else Color(0.65, 0.45, 0.95))
	# Squat during pre-jump, tuck once airborne
	fighter.set_pose(&"crouch")


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	if not is_airborne:
		if elapsed_frames >= fighter.data.prejump_frames:
			_take_off(fighter)
		return

	_airborne_frames += 1
	# Skip the take-off frame, when is_on_floor() still reports the ground
	if _airborne_frames > 1 and fighter.is_on_floor():
		fighter.velocity.x = 0.0
		fighter.return_to_neutral()
		return

	if _airborne_frames > 1 and not has_attacked:
		has_attacked = fighter.try_consume_buffered_attack(null, true)


func _take_off(fighter: Fighter) -> void:
	is_airborne = true
	fighter.set_pose(&"jump")
	jump_direction = fighter.input_buffer.get_horizontal_direction()
	var speed := fighter.data.jump_horizontal_speed
	if is_super_jump:
		speed *= fighter.data.super_jump_distance_scale
	fighter.velocity.x = jump_direction * speed
	fighter.velocity.y = fighter.data.jump_velocity
