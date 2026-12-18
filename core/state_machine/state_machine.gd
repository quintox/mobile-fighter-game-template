class_name StateMachine
extends Node

## Deterministic Finite State Machine driven by Godot's fixed 60 FPS physics tick.

signal state_changed(previous_state: StringName, new_state: StringName)

@export var initial_state: State
## When true, the owner calls physics_tick() and this node does not tick on its own.
@export var manual_tick: bool = false

var current_state: State
var states: Dictionary = {}


func _ready() -> void:
	var owner_node := get_parent()
	for child in get_children():
		if child is State:
			states[child.name] = child
			child.state_machine = self
			child.actor = owner_node

	if initial_state:
		current_state = initial_state
		current_state.enter()

	# Set here, not before add_child: Godot turns physics processing on at ready
	set_physics_process(not manual_tick)


func _unhandled_input(event: InputEvent) -> void:
	if current_state:
		current_state.handle_input(event)


func _physics_process(delta: float) -> void:
	physics_tick(delta)


func physics_tick(delta: float) -> void:
	if current_state:
		current_state.physics_update(delta)


func transition_to(target_state_name: StringName, msg: Dictionary = {}) -> void:
	if not states.has(target_state_name):
		push_warning("StateMachine: Attempted transition to unknown state '%s'" % target_state_name)
		return

	var previous_name: StringName = current_state.name if current_state else &""
	if current_state:
		current_state.exit()

	current_state = states[target_state_name]
	current_state.enter(msg)
	state_changed.emit(previous_name, current_state.name)
