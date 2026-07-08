class_name NpcData
extends Resource


# Define a single NPC identity and base stats.

@export var npc_id: String = ""
@export var npc_name: String = ""
@export var texture: Texture2D = null
## NPCS move slower than the player for a more natural feel.
@export var walk_speed: float = 60.0
## Daily schedule. Leave empty for NPCS that just wander.
@export var schedule: Array[ScheduleEntry]
## Multiple food waypoints and the NPC travels to the closest on when hungry.
## Leave empty if this NPC has no hunger needs.
@export var food_waypoints: Array[String] = []
