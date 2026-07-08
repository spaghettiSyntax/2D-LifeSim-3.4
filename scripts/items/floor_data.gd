class_name FloorData
extends Resource


## Define a single paintable floor tile.

@export var id: String = ""
@export var label: String = ""
@export var preview: Texture2D = null

## TileSet AtlasSource ID.
## Check this BEFORE creating .tres files: open the TileSet editor, look at
## the AtlasSource panel. The number next to the source IS the ID.
@export var source_id: int = 0

@export var atlas_coords: Vector2i = Vector2i(0, 0)
