@warning_ignore_start("untyped_declaration")
class_name NpcWanderState
extends NpcState


const WANDER_RADIUS: float = 64.0
const MAX_WANDER_TIME: float = 6.0

var _elapsed: float = 0.0


func state_name() -> String:
	return "wander"
	
	
func enter(npc) -> void:
	_elapsed = 0.0
	var offset: Vector2 = Vector2(
		randf_range(-WANDER_RADIUS, WANDER_RADIUS),
		randf_range(-WANDER_RADIUS, WANDER_RADIUS)
	) 
	npc.set_target(npc.global_position + offset)
	
	
func update(npc, delta: float) -> NpcState:
	_elapsed += delta
	if npc.is_nav_finished() or _elapsed >= MAX_WANDER_TIME:
		return NpcIdleState.new()
	return null
