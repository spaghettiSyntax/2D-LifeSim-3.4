@warning_ignore_start("untyped_declaration")
class_name NpcSleepState
extends NpcState


func state_name() -> String:
	return "sleeping"
	
	
func enter(npc) -> void:
	npc.is_sleeping = true
	print("NpcBase [%s] going to sleep." % npc.name)
	
	
func exit(npc) -> void:
	npc.is_sleeping = false
	print("NpcBase [%s] waking up." % npc.name)
