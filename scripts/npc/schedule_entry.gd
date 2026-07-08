class_name ScheduleEntry
extends Resource

## The in-game hour this entry activates. Uses 24-hour format 0 = midnight, 12 = noon)
@export_range(0, 23) var hour: int = 8


## Must match the Name property of a Node2D in the 'waypoints' group.
@export var waypoint_name: String = ""


## If true, NPC enters NpcSleepState on arrival instead of NpcIdleState
@export var is_sleep_entry: bool = false
