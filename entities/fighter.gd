class_name Fighter
extends CharacterBody2D

## Base playable/AI fighter node driven by FighterData and a deterministic StateMachine.

signal health_changed(current_hp: int, max_hp: int)
signal super_changed(current_super: int, max_super: int)
signal defeated(fighter: Fighter)

## Collision layer for fighter bodies: they collide with the world (layer 1), not each other.
const FIGHTER_LAYER: int = 4
const GROUP: StringName = &"fighters"

## Deceleration per frame for knockback, blockstun and wall pushback.
const PUSHBACK_DECEL: float = 25.0

@export var data: FighterData
@export var player_prefix: String = "p1_"
@export var is_ai_controlled: bool = false
@export var facing_direction: int = 1  # 1 = right, -1 = left

var current_health: int = 1000
var current_super: int = 0
var frame_count: int = 0
var hitstop_remaining: int = 0
var current_move_id: StringName = &""
var is_crouching: bool = false
## Pushback this fighter takes from a hit it landed on a defender at a wall.
var wall_pushback: float = 0.0

var input_buffer: InputBuffer
var state_machine: StateMachine
var hurtbox: Hurtbox
var hitbox: Hitbox
var _body_visual: ColorRect
var _facing_indicator: ColorRect
## Attacker of the last hit, until its pushback has reached a wall or the stun ends.
var _pushback_attacker: Fighter
## Side (-1 or 1) this fighter was on relative to each other fighter, by instance id.
var _pushbox_sides: Dictionary = {}


func _ready() -> void:
	if data == null:
		data = _build_default_fighter_data()

	current_health = data.max_health
	add_to_group(GROUP)
	# Fighters do not collide as bodies; the pushbox keeps them apart sideways
	collision_layer = FIGHTER_LAYER
	collision_mask = 1
	input_buffer = InputBuffer.new(player_prefix, not is_ai_controlled)

	_setup_visuals()
	_setup_collision_boxes()
	_setup_state_machine()


func _physics_process(delta: float) -> void:
	frame_count += 1
	_face_opponent()
	input_buffer.update(frame_count, facing_direction)

	# Pause simulation ticks during impact hitstop frames
	if hitstop_remaining > 0:
		hitstop_remaining -= 1
		return

	if not is_on_floor():
		velocity.y += data.gravity * delta

	if state_machine:
		state_machine.physics_tick(delta)

	var pushed_x := velocity.x
	move_and_slide()
	_transfer_pushback_at_wall(pushed_x)
	_apply_wall_pushback(delta)
	_resolve_pushboxes()


func set_facing(dir: int) -> void:
	facing_direction = 1 if dir >= 0 else -1
	if _facing_indicator:
		_facing_indicator.position.x = 12.0 if facing_direction == 1 else -24.0


## Idle and Walk always turn to face the opponent; a jump turns once it has crossed
## over, but not after an air attack.
func can_turn_around() -> bool:
	var state := state_machine.current_state
	if state is FighterJumpState:
		return not (state as FighterJumpState).has_attacked
	return state.name in [&"Idle", &"Walk"]


func _face_opponent() -> void:
	if not can_turn_around():
		return
	var opponent := _nearest_opponent()
	if opponent == null:
		return
	# Use the side the pushbox accepted, so a blocked cross-over does not turn the fighter
	var side: int = _pushbox_sides.get(opponent.get_instance_id(), 0)
	if side == 0:
		side = int(signf(global_position.x - opponent.global_position.x))
	if side != 0:
		set_facing(-side)


func _nearest_opponent() -> Fighter:
	var nearest: Fighter
	for node in get_tree().get_nodes_in_group(GROUP):
		var other := node as Fighter
		if other == null or other == self:
			continue
		var distance := absf(other.global_position.x - global_position.x)
		if nearest == null or distance < absf(nearest.global_position.x - global_position.x):
			nearest = other
	return nearest


func set_crouching(value: bool) -> void:
	if is_crouching == value:
		return
	is_crouching = value
	var size := data.crouching_hurtbox_size if value else data.standing_hurtbox_size
	hurtbox.set_dimensions(size)
	_body_visual.size = size
	_body_visual.position = Vector2(-size.x * 0.5, -size.y)
	_facing_indicator.position.y = -size.y + 14.0


func wants_to_jump() -> bool:
	return is_on_floor() and input_buffer.is_holding_up()


## FORWARD or BACK after a double-tap, else NEUTRAL. Consumes the double-tap.
func wants_dash() -> MoveData.DirectionModifier:
	return input_buffer.consume_double_tap(data.dash_input_window)


## Starts a Dash or Backdash after a double-tap. Use it from grounded neutral states.
func try_dash() -> bool:
	match wants_dash():
		MoveData.DirectionModifier.FORWARD:
			state_machine.transition_to(&"Dash")
			return true
		MoveData.DirectionModifier.BACK:
			state_machine.transition_to(&"Backdash")
			return true
	return false


func wants_super_jump() -> bool:
	return input_buffer.had_down_tap(data.super_jump_tap_max_frames, data.super_jump_input_window)


## Goes back to Crouch if down is held, else Idle. Use it when an action ends.
## In the air, the fighter falls (Jump) with its air attack used up.
func return_to_neutral() -> void:
	if not is_on_floor():
		state_machine.transition_to(&"Jump", {"falling": true})
		return
	state_machine.transition_to(&"Crouch" if input_buffer.is_holding_down() else &"Idle")


func set_body_color(color: Color) -> void:
	if _body_visual:
		_body_visual.color = color


func try_consume_buffered_attack(active_move: MoveData = null, airborne: bool = false) -> bool:
	var buffered := input_buffer.peek_latest()
	if buffered == null:
		return false

	var chain_id := active_move.move_id if active_move else &""
	var next_move := data.find_move(buffered.button, buffered.direction, chain_id, airborne)
	if next_move == null:
		return false

	# Enforce cancel rules if interrupting an active attack
	if active_move != null:
		var is_chain := active_move.next_combo_move_id == next_move.move_id
		var is_special_cancel := (
			next_move.button == MoveData.ButtonType.SPECIAL and active_move.can_cancel_into_special
		)
		if not is_chain and not is_special_cancel:
			return false

	if next_move.super_cost > current_super:
		return false

	input_buffer.consume_latest()
	current_super -= next_move.super_cost
	super_changed.emit(current_super, data.max_super)
	state_machine.transition_to(&"Attack", {"move": next_move})
	return true


func _setup_visuals() -> void:
	_body_visual = ColorRect.new()
	_body_visual.size = data.standing_hurtbox_size
	_body_visual.position = Vector2(
		-data.standing_hurtbox_size.x * 0.5, -data.standing_hurtbox_size.y
	)
	_body_visual.color = Color(0.25, 0.65, 0.95)
	add_child(_body_visual)

	_facing_indicator = ColorRect.new()
	_facing_indicator.size = Vector2(12.0, 12.0)
	_facing_indicator.position = Vector2(
		12.0 if facing_direction == 1 else -24.0, -data.standing_hurtbox_size.y + 14.0
	)
	_facing_indicator.color = Color.WHITE
	add_child(_facing_indicator)

	# World collision (floor and walls). Fighters are kept apart by get_pushbox_rect()
	var pushbox := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = data.standing_hurtbox_size
	pushbox.shape = rect
	pushbox.position = Vector2(0.0, -data.standing_hurtbox_size.y * 0.5)
	add_child(pushbox)


func _setup_collision_boxes() -> void:
	hurtbox = Hurtbox.new()
	hurtbox.owner_fighter = self
	add_child(hurtbox)
	hurtbox.set_dimensions(data.standing_hurtbox_size)
	hurtbox.hit_received.connect(_on_hit_received)

	hitbox = Hitbox.new()
	hitbox.owner_fighter = self
	add_child(hitbox)
	hitbox.hit_landed.connect(_on_hit_landed)


func _setup_state_machine() -> void:
	state_machine = StateMachine.new()
	state_machine.name = "StateMachine"
	# Fighter ticks the StateMachine itself so hitstop can pause it
	state_machine.manual_tick = true

	var idle := FighterIdleState.new()
	idle.name = &"Idle"
	var walk := FighterWalkState.new()
	walk.name = &"Walk"
	var crouch := FighterCrouchState.new()
	crouch.name = &"Crouch"
	var jump := FighterJumpState.new()
	jump.name = &"Jump"
	var dash := FighterDashState.new()
	dash.name = &"Dash"
	var backdash := FighterBackdashState.new()
	backdash.name = &"Backdash"
	var blockstun := FighterBlockstunState.new()
	blockstun.name = &"Blockstun"
	var attack := FighterAttackState.new()
	attack.name = &"Attack"
	var hitstun := FighterHitstunState.new()
	hitstun.name = &"Hitstun"
	var knockdown := FighterKnockdownState.new()
	knockdown.name = &"Knockdown"
	var ko := FighterKOState.new()
	ko.name = &"KO"

	state_machine.add_child(idle)
	state_machine.add_child(walk)
	state_machine.add_child(crouch)
	state_machine.add_child(jump)
	state_machine.add_child(dash)
	state_machine.add_child(backdash)
	state_machine.add_child(blockstun)
	state_machine.add_child(attack)
	state_machine.add_child(hitstun)
	state_machine.add_child(knockdown)
	state_machine.add_child(ko)
	state_machine.initial_state = idle
	add_child(state_machine)


func _on_hit_landed(_target: Node, move: MoveData, blocked: bool) -> void:
	hitstop_remaining = get_hitstop_frames(move, blocked)
	if not blocked:
		current_super = mini(current_super + move.super_gain_on_hit, data.max_super)
		super_changed.emit(current_super, data.max_super)

	if state_machine.current_state is FighterAttackState:
		(state_machine.current_state as FighterAttackState).has_connected = true


## Blocked hits freeze for half the move's hitstop.
func get_hitstop_frames(move: MoveData, blocked: bool) -> int:
	return floori(move.hitstop_frames / 2.0) if blocked else move.hitstop_frames


## Grounded, holding back from a neutral, moving or blocking state, with a matching posture.
func can_block(move: MoveData) -> bool:
	if not is_on_floor():
		return false
	if not state_machine.current_state.name in [&"Idle", &"Walk", &"Crouch", &"Blockstun"]:
		return false
	if input_buffer.get_horizontal_direction() != -facing_direction:
		return false
	var crouching := input_buffer.is_holding_down()
	if crouching:
		return move.hit_level != MoveData.HitLevel.HIGH
	return move.hit_level != MoveData.HitLevel.LOW


## Pushbox in global space. Raised in the air, so a high enough jump passes over the opponent.
func get_pushbox_rect() -> Rect2:
	var size := data.pushbox_size
	var lift := 0.0 if is_on_floor() else data.air_pushbox_lift
	return Rect2(
		global_position.x - size.x * 0.5, global_position.y - lift - size.y, size.x, size.y
	)


## Pushes overlapping pushboxes apart sideways. A jump can swap sides only if both
## fighters fit in the new order: a cornered fighter keeps the corner when there is no room
## behind it. This fighter moves first; if a wall stops it, the other fighter moves.
func _resolve_pushboxes() -> void:
	for node in get_tree().get_nodes_in_group(GROUP):
		var other := node as Fighter
		if other == null or other == self:
			continue
		var key := other.get_instance_id()
		var dx := global_position.x - other.global_position.x
		var side_prev: int = _pushbox_sides.get(key, 0)
		var side_now := int(signf(dx))
		if side_now == 0:
			side_now = side_prev if side_prev != 0 else -facing_direction
		if side_prev == 0:
			side_prev = side_now

		# Passing over in the air counts only if both fit in the new order
		var side := side_now
		if side_now != side_prev and not _fits_in_order(other, side_now):
			side = side_prev
		if get_pushbox_rect().intersects(other.get_pushbox_rect()):
			_separate(other, side)
		_pushbox_sides[key] = side


func _pushbox_gap(other: Fighter) -> float:
	return (data.pushbox_size.x + other.data.pushbox_size.x) * 0.5


## True if this fighter on `side` of the other fits without either passing a wall.
func _fits_in_order(other: Fighter, side: int) -> bool:
	var gap := _pushbox_gap(other)
	var mine := Vector2(other.global_position.x + side * gap - global_position.x, 0.0)
	var theirs := Vector2(global_position.x - side * gap - other.global_position.x, 0.0)
	return (
		not test_move(global_transform, mine)
		and not other.test_move(other.global_transform, theirs)
	)


## Puts this fighter on `side` of the other, touching. Walls stop it; the other takes the rest.
func _separate(other: Fighter, side: int) -> void:
	var gap := _pushbox_gap(other)
	move_and_collide(Vector2(other.global_position.x + side * gap - global_position.x, 0.0))
	var remaining := global_position.x - side * gap - other.global_position.x
	if side * remaining < 0.0:
		other.move_and_collide(Vector2(remaining, 0.0))


## A stunned defender pushed into a wall gives the pushback it has left to the attacker.
func _transfer_pushback_at_wall(pushed_x: float) -> void:
	if _pushback_attacker == null:
		return
	if not is_instance_valid(_pushback_attacker) or not _is_in_pushback_state():
		_pushback_attacker = null
		return
	if pushed_x == 0.0:
		return
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		if collision.get_collider() is StageWall and pushed_x * collision.get_normal().x < 0.0:
			_pushback_attacker.wall_pushback = -pushed_x
			_pushback_attacker = null
			return


func _apply_wall_pushback(delta: float) -> void:
	if wall_pushback == 0.0:
		return
	move_and_collide(Vector2(wall_pushback * delta, 0.0))
	wall_pushback = move_toward(wall_pushback, 0.0, PUSHBACK_DECEL)


func _is_in_pushback_state() -> bool:
	return state_machine.current_state.name in [&"Hitstun", &"Blockstun", &"Knockdown"]


func is_defeated() -> bool:
	return state_machine.current_state is FighterKOState


## Knocked-down fighters cannot be hit until they finish getting up; a backdash
## cannot be hit during its first frames.
func is_invulnerable() -> bool:
	var state := state_machine.current_state
	if state is FighterBackdashState:
		return (state as FighterBackdashState).is_invincible()
	return state is FighterKnockdownState


func _on_hit_received(_hitbox: Hitbox, move: MoveData, attacker: Node) -> void:
	if is_defeated() or is_invulnerable():
		return

	var push_dir := 1 if (attacker and attacker.global_position.x < global_position.x) else -1
	var knockback := Vector2(move.knockback_velocity.x * push_dir, move.knockback_velocity.y)
	_pushback_attacker = attacker as Fighter

	if can_block(move):
		hurtbox.last_hit_blocked = true
		hitstop_remaining = get_hitstop_frames(move, true)
		(
			state_machine
			. transition_to(
				&"Blockstun",
				{
					"stun_frames": move.blockstun_frames,
					"pushback": knockback.x,
					"crouching": input_buffer.is_holding_down(),
				}
			)
		)
		return

	hitstop_remaining = move.hitstop_frames
	current_health = maxi(current_health - move.damage, 0)
	health_changed.emit(current_health, data.max_health)

	if current_health <= 0:
		state_machine.transition_to(&"KO", {"knockback": knockback})
		defeated.emit(self)
		return

	if move.causes_knockdown:
		state_machine.transition_to(&"Knockdown", {"knockback": knockback})
		return

	state_machine.transition_to(
		&"Hitstun", {"stun_frames": move.hitstun_frames, "knockback": knockback}
	)


func _build_default_fighter_data() -> FighterData:
	var fallback := FighterData.new()

	var jab1 := MoveData.new()
	jab1.move_id = &"jab_1"
	jab1.display_name = "Light Punch"
	jab1.button = MoveData.ButtonType.PUNCH
	jab1.startup_frames = 4
	jab1.active_frames = 3
	jab1.recovery_frames = 8
	jab1.damage = 40
	jab1.next_combo_move_id = &"jab_2"

	var jab2 := MoveData.new()
	jab2.move_id = &"jab_2"
	jab2.display_name = "Straight Punch"
	jab2.button = MoveData.ButtonType.PUNCH
	jab2.startup_frames = 5
	jab2.active_frames = 4
	jab2.recovery_frames = 10
	jab2.damage = 65
	jab2.knockback_velocity = Vector2(240.0, 0.0)

	var kick := MoveData.new()
	kick.move_id = &"roundhouse_kick"
	kick.display_name = "Roundhouse Kick"
	kick.button = MoveData.ButtonType.KICK
	kick.startup_frames = 7
	kick.active_frames = 4
	kick.recovery_frames = 14
	kick.damage = 85
	kick.hitbox_offset = Vector2(58.0, -45.0)
	kick.hitbox_size = Vector2(68.0, 36.0)
	kick.knockback_velocity = Vector2(300.0, 0.0)

	var sweep := MoveData.new()
	sweep.move_id = &"sweep"
	sweep.display_name = "Sweep"
	sweep.button = MoveData.ButtonType.KICK
	sweep.direction = MoveData.DirectionModifier.DOWN
	sweep.startup_frames = 8
	sweep.active_frames = 4
	sweep.recovery_frames = 20
	sweep.hit_level = MoveData.HitLevel.LOW
	sweep.causes_knockdown = true
	sweep.can_cancel_into_special = false
	sweep.hitstop_frames = 8
	sweep.damage = 70
	sweep.hitbox_offset = Vector2(60.0, -14.0)
	sweep.hitbox_size = Vector2(80.0, 24.0)
	sweep.knockback_velocity = Vector2(160.0, -240.0)

	var special := MoveData.new()
	special.move_id = &"dash_upper"
	special.display_name = "Rising Special"
	special.button = MoveData.ButtonType.SPECIAL
	special.startup_frames = 6
	special.active_frames = 5
	special.recovery_frames = 16
	special.hit_level = MoveData.HitLevel.HIGH
	special.hitstop_frames = 10
	special.hitstun_frames = 20
	special.damage = 140
	special.hitbox_offset = Vector2(54.0, -60.0)
	special.hitbox_size = Vector2(64.0, 72.0)
	special.knockback_velocity = Vector2(360.0, -180.0)

	fallback.moves = [jab1, jab2, kick, sweep, special]
	fallback.moves.append_array(_build_default_air_moves())
	return fallback


func _build_default_air_moves() -> Array[MoveData]:
	var air_punch := _air_move(&"air_punch", "Jumping Punch", MoveData.ButtonType.PUNCH)
	air_punch.startup_frames = 4
	air_punch.active_frames = 5
	air_punch.recovery_frames = 8
	air_punch.damage = 45
	air_punch.hitbox_offset = Vector2(40.0, -30.0)
	air_punch.hitbox_size = Vector2(48.0, 32.0)

	var air_kick := _air_move(&"air_kick", "Jumping Kick", MoveData.ButtonType.KICK)
	air_kick.startup_frames = 6
	air_kick.active_frames = 6
	air_kick.recovery_frames = 10
	air_kick.damage = 70
	air_kick.hitbox_offset = Vector2(44.0, 8.0)
	air_kick.hitbox_size = Vector2(60.0, 48.0)
	air_kick.knockback_velocity = Vector2(220.0, 0.0)

	var air_special := _air_move(&"air_special", "Diving Special", MoveData.ButtonType.SPECIAL)
	air_special.startup_frames = 7
	air_special.active_frames = 6
	air_special.recovery_frames = 14
	air_special.hitstop_frames = 9
	air_special.hitstun_frames = 18
	air_special.damage = 100
	air_special.hitbox_offset = Vector2(40.0, 12.0)
	air_special.hitbox_size = Vector2(64.0, 56.0)
	air_special.knockback_velocity = Vector2(300.0, -120.0)

	return [air_punch, air_kick, air_special]


## Air moves hit high and cannot chain or cancel: one attack per jump.
func _air_move(id: StringName, display: String, button: MoveData.ButtonType) -> MoveData:
	var move := MoveData.new()
	move.move_id = id
	move.display_name = display
	move.button = button
	move.is_air_move = true
	move.hit_level = MoveData.HitLevel.HIGH
	move.can_cancel_into_special = false
	return move
