class_name State
extends Node

## Base class for all fighter states in the deterministic state machine.

var state_machine: StateMachine
var actor: Node
var elapsed_frames: int = 0


func enter(_msg: Dictionary = {}) -> void:
	elapsed_frames = 0


func exit() -> void:
	pass


func handle_input(_event: InputEvent) -> void:
	pass


func physics_update(_delta: float) -> void:
	elapsed_frames += 1


func transition_to(target_state_name: StringName, msg: Dictionary = {}) -> void:
	if state_machine:
		state_machine.transition_to(target_state_name, msg)
