extends Node2D


@export var npc_scene: PackedScene # Assign npc_base.tscn


func _ready() -> void:
	GameEvents.register_foundation("npc")
	print("NpcManager: Ready.")
	
	
# Spawn API for future episodes
func spawn_npc(npc_data: NpcData, spawn_pos: Vector2) -> void:
	if npc_scene == null:
		push_error("NpcManager: npc_scene not assigned!")
		return
		
	var npc: Node2D = npc_scene.instantiate()
	npc.position = spawn_pos
	add_child(npc)
	npc.setup(npc_data)
