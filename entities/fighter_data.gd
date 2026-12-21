class_name FighterData
extends Resource

## Data-driven profile defining a playable fighter's stats and move list.

@export var fighter_id: StringName = &"dummy_striker"
@export var display_name: String = "Dummy Striker"

@export_group("Body")
## Fighter size compared to the base size, a 110 px tall stick figure. Give every size in this
## file for the base size: copy_for_fighter() multiplies the body, boxes, jumps and launches by
## it. Walk, run and dash speeds are not scaled.
@export var body_scale: float = 1.0
## body_scale already applied to the sizes of this copy (1.0 for data loaded from a file).
@export_storage var applied_scale: float = 1.0

@export_group("Base Stats")
@export var max_health: int = 1000
@export var max_super: int = 100
@export var walk_forward_speed: float = 240.0
@export var walk_backward_speed: float = 190.0
@export var jump_velocity: float = -620.0
@export var jump_horizontal_speed: float = 260.0
## Grounded frames before take-off.
@export var prejump_frames: int = 4

@export_group("Super Jump")
## Horizontal distance of a super jump compared to a normal jump (1.6 = 60% more).
@export var super_jump_distance_scale: float = 1.6
## Super jump input: tap down for at most this many frames...
@export var super_jump_tap_max_frames: int = 8
## ...then press up within this many frames after down is released.
@export var super_jump_input_window: int = 10
@export var gravity: float = 1800.0

@export_group("Dash")
## Double-tap: the second press must come at most this many frames after the first release.
@export var dash_input_window: int = 12
## Run speed while forward is held after a forward double-tap.
@export var run_speed: float = 440.0
## Frames to stop after forward is released.
@export var run_stop_frames: int = 6
## Backdash: a short, low hop back.
@export var backdash_speed: float = 330.0
@export var backdash_jump_velocity: float = -300.0
## Frames at the start of a backdash that cannot be hit.
@export var backdash_invincible_frames: int = 6
## Grounded frames after the backdash lands.
@export var backdash_recovery_frames: int = 6

@export_group("Knockdown")
## Frames lying on the ground after landing from a knockdown.
@export var knockdown_frames: int = 30
## Frames to get up before the fighter can act again.
@export var wakeup_frames: int = 20

@export_group("Hurtbox Dimensions")
@export var standing_hurtbox_size: Vector2 = Vector2(48.0, 110.0)
@export var crouching_hurtbox_size: Vector2 = Vector2(48.0, 70.0)

@export_group("Pushbox")
## Keeps fighters apart sideways. Lower than the body, so a jump can pass over it.
@export var pushbox_size: Vector2 = Vector2(48.0, 80.0)
## In the air the pushbox is raised by this much (tucked legs).
@export var air_pushbox_lift: float = 40.0

@export_group("Move List")
@export var moves: Array[MoveData] = []


## Deep copy for one fighter: the stats and every move are its own, sized by body_scale.
func copy_for_fighter() -> FighterData:
	var copy := duplicate() as FighterData
	# Scale only what is not scaled yet, so a copy of a copy keeps its size
	var factor := body_scale / applied_scale
	copy.applied_scale = body_scale
	copy.standing_hurtbox_size *= factor
	copy.crouching_hurtbox_size *= factor
	copy.pushbox_size *= factor
	copy.air_pushbox_lift *= factor
	# Jumps and gravity together: same air time, arcs scaled to the body
	copy.jump_velocity *= factor
	copy.jump_horizontal_speed *= factor
	copy.backdash_jump_velocity *= factor
	copy.gravity *= factor
	var own_moves: Array[MoveData] = []
	for move in moves:
		var own := move.duplicate() as MoveData
		own.hitbox_offset *= factor
		own.hitbox_size *= factor
		own.knockback_velocity.y *= factor
		own_moves.append(own)
	copy.moves = own_moves
	return copy


func find_move(
	button: MoveData.ButtonType,
	direction: MoveData.DirectionModifier,
	current_move_id: StringName = &"",
	airborne: bool = false
) -> MoveData:
	# 1. Check for an active target auto-combo follow-up first (e.g., P -> P -> P)
	if current_move_id != &"":
		for move in moves:
			if move.move_id == current_move_id and move.next_combo_move_id != &"":
				var next_move := get_move_by_id(move.next_combo_move_id)
				if next_move and next_move.button == button and next_move.is_air_move == airborne:
					return next_move

	# 2. Match exact button + directional modifier (e.g., Forward + SP)
	for move in moves:
		if move.is_air_move != airborne:
			continue
		if move.button == button and move.direction == direction:
			return move

	# 3. Fallback to Neutral button version if directional variant doesn't exist
	if direction != MoveData.DirectionModifier.NEUTRAL:
		for move in moves:
			if move.is_air_move != airborne:
				continue
			if move.button == button and move.direction == MoveData.DirectionModifier.NEUTRAL:
				return move

	return null


func get_move_by_id(id: StringName) -> MoveData:
	for move in moves:
		if move.move_id == id:
			return move
	return null
