@warning_ignore_start("untyped_declaration")
class_name NpcTravelState
extends NpcState


var _destination: Vector2
var _on_arrive: NpcState


func _init(destination: Vector2, on_arrive: NpcState = null) -> void:
	_destination = destination
	_on_arrive = on_arrive if on_arrive != null else NpcIdleState.new()
	
	
func state_name() -> String:
	return "travel"
	
	
func enter(npc) -> void:
	npc.set_target(_destination)
	
	
func update(npc, _delta: float) -> NpcState:
	if npc.is_nav_finished():
		return _on_arrive
	return null
