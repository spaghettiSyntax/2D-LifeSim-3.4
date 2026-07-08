@warning_ignore_start("untyped_declaration")
class_name NpcRecoverState
extends NpcState


var _need_key: String
var _elapsed: float = 0.0
var _duration: float = 0.0


func _init(need_key: String) -> void:
	_need_key = need_key
	_duration = 30.0 * GameClock.seconds_per_minute # 30 game minutes in real seconds
	
	
func state_name() -> String:
	return "recovering"
	
	
func enter(_npc) -> void:
	_elapsed = 0.0
	
	
func update(npc, delta: float) -> NpcState:
	_elapsed += delta
	if _elapsed >= _duration:
		npc.recover_need(_need_key)
		return NpcIdleState.new(false) # Stay put, don't wander after eating
	return null
