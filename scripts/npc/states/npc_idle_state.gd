@warning_ignore_start("untyped_declaration")
class_name NpcIdleState
extends NpcState

const IDLE_DURATION: float = 2.0

var _elapsed: float = 0.0
var _loop: bool = true


## loop = false = stay idle indefinitely, true = wandering.
func _init(loop: bool = true) -> void:
	_loop = loop


func state_name() -> String:
	return "idle"
	
	
func enter(_npc) -> void:
	_elapsed = 0.0
	
	
func update(_npc, delta: float) -> NpcState:
	if not _loop:
		return null # Stay indefinitely, schedule will override
	_elapsed += delta
	if _elapsed >= IDLE_DURATION:
		return NpcWanderState.new()
	return null
