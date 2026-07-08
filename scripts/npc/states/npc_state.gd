@warning_ignore_start("untyped_declaration")
class_name NpcState
extends RefCounted


## Called once when this state becomes active
func enter(_npc) -> void:
	pass
	
	
## Called once before transitioning to a new state.
func exit(_npc) -> void:
	pass
	
	
## Called every phsyics frame.
## Return null to stay. Return a new NpcState instance to transition.
func update(_npc, _delta: float) -> NpcState:
	return null
	
	
func state_name() -> String:
	return "base"
