class_name CropData
extends PlaceableItem


# growth stages[0] = day 1 appearance, [1] = day 2, etc.
@export var growth_stages: Array[Texture2D] = []

# In-game days between each stage advancing
@export var days_to_grow: int = 3
