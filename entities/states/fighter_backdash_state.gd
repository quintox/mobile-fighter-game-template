class_name FighterBackdashState
extends State

## A short, low hop back to gain distance. The first backdash_invincible_frames cannot be hit.
## No blocking or attacks until it ends, after backdash_recovery_frames on the ground.

var is_landed: bool = false
var _landed_frames: int = 0


func enter(_msg: Dictionary = {}) -> void:
	super.enter(_msg)
	is_landed = false
	_landed_frames = 0
	var fighter := actor as Fighter
	if not fighter:
		return

	fighter.hitbox.deactivate()
	fighter.set_crouching(false)
	fighter.hurtbox.set_deferred("monitorable", false)
	fighter.velocity = Vector2(
		-fighter.facing_direction * fighter.data.backdash_speed, fighter.data.backdash_jump_velocity
	)
	fighter.set_body_color(Color(0.95, 0.95, 0.55))
	fighter.set_pose(&"backdash")


func exit() -> void:
	var fighter := actor as Fighter
	if fighter:
		fighter.hurtbox.set_deferred("monitorable", true)


func is_invincible() -> bool:
	var fighter := actor as Fighter
	return fighter != null and elapsed_frames < fighter.data.backdash_invincible_frames


func physics_update(delta: float) -> void:
	super.physics_update(delta)
	var fighter := actor as Fighter
	if not fighter:
		return

	if elapsed_frames == fighter.data.backdash_invincible_frames:
		fighter.hurtbox.set_deferred("monitorable", true)
		fighter.set_body_color(Color(0.85, 0.8, 0.35))

	if not is_landed:
		# Skip the take-off frame, when is_on_floor() still reports the ground
		if elapsed_frames > 1 and fighter.is_on_floor():
			is_landed = true
			fighter.velocity.x = 0.0
		return

	_landed_frames += 1
	if _landed_frames >= fighter.data.backdash_recovery_frames:
		fighter.return_to_neutral()
