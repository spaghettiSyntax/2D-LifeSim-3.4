class_name PlaceableItem
extends Resource


## Base class for all itemes the player can place in the world.
## Contains only the shared contract! Subclasses add their own fields.

@export var id: String = ""
@export var label: String = ""
@export var texture: Texture2D = null

# Grid size in tiles. Vector2i(1, 1) = single tile
@export var size: Vector2i = Vector2i(1, 1)
