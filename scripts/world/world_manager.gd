extends Node2D


# States
enum PlacementState {
	INSPECTING,
	PLACING,
	PAINTING
}

var current_state: PlacementState = PlacementState.INSPECTING
var _active_item: PlaceableItem = null # This is a FunitureItem OR a CropData item
var _active_floor: FloorData = null

# Grid Data
## Maps Vector2i grid positions to item ID strings
var _furniture_cells: Dictionary = {}
var _crop_cells : Dictionary = {}
var _painted_cells: Dictionary = {}

# Node References
@export var floor_layer: TileMapLayer
@export var paint_layer: TileMapLayer
@export var hotkey_hud: Control
@export var furniture_catalog_ui: Control
@export var floor_catalog_ui: Control
@export var crop_catalog_ui: Control
@export var furniture_catalog_data: FurnitureCatalogData
@export var crop_catalog_data: CropCatalogData
@export var floor_catalog_data: FloorCatalogData

@onready var _ghost: Sprite2D = $GhostSprite
@onready var _placed: Node2D = $PlacedItems


func _ready() -> void:
	GameEvents.register_foundation("world")
	_ghost.modulate.a = 0.0
	furniture_catalog_ui.furniture_item_selected.connect(_on_furniture_item_selected)
	floor_catalog_ui.tile_selected.connect(_on_floor_tile_selected)
	crop_catalog_ui.crop_selected.connect(_on_crop_selected)
	add_to_group(SaveManager.SAVEABLE_GROUP)
	_update_hotkey_hud()
	print("WorldManager: Ready.")
	
	
func _process(_delta: float) -> void:
	if current_state == PlacementState.PLACING and _active_item != null:
		_update_ghost()
	elif current_state == PlacementState.PAINTING and _active_floor != null:
		_update_paint_ghost()
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_paint_tile_at(_get_mouse_grid_pos())
		
		
func _update_ghost() -> void:
	var grid_pos: Vector2i = _get_mouse_grid_pos()
	_ghost.global_position = floor_layer.map_to_local(grid_pos)
	
	# Red mean occupied OR no floor tile at the position
	var no_floor: bool = floor_layer.get_cell_source_id(grid_pos) == -1
	var unbuildable: bool = _is_unbuildable(grid_pos)
	if _furniture_cells.has(grid_pos) \
		or _crop_cells.has(grid_pos) \
		or no_floor \
		or unbuildable:
		_ghost.modulate = Color(1.0, 0.2, 0.2, 0.6)
	else:
		_ghost.modulate = Color(0.2, 1.0, 0.2, 0.6)
	

func _update_paint_ghost() -> void:
	var grid_pos: Vector2i = _get_mouse_grid_pos()
	_ghost.global_position = floor_layer.map_to_local(grid_pos)
	if floor_layer.get_cell_source_id(grid_pos) == -1:
		_ghost.modulate = Color(1.0, 0.2, 0.2, 0.6)
	else:
		_ghost.modulate = Color(1.0, 1.0, 1.0, 0.6)
		
	
func _get_mouse_grid_pos() -> Vector2i:
	return floor_layer.local_to_map(get_global_mouse_position())
	
	
# Input

func _unhandled_input(event: InputEvent) -> void:
	# 1: Floor Catalog Toggle
	if Input.is_action_just_pressed("toggle_paint"):
		furniture_catalog_ui.hide()
		crop_catalog_ui.hide()
		if floor_catalog_ui.visible:
			return
		elif current_state == PlacementState.PAINTING:
			_exit_current_state()
			_enter_painting_mode()
			floor_catalog_ui.show()
		elif current_state == PlacementState.PLACING:
			_exit_current_state()
			_enter_painting_mode()
			floor_catalog_ui.show()
		else:
			floor_catalog_ui.show()
			_enter_painting_mode()
		return
		
	# 2: Furniture Catalog Toggle
	if Input.is_action_just_pressed("open_furniture_catalog"):
		floor_catalog_ui.hide()
		crop_catalog_ui.hide()
		if furniture_catalog_ui.visible:
			return
		elif current_state == PlacementState.PLACING:
			# Clear active item ghost
			_exit_current_state()
			# Reenter place mode
			_enter_placing_mode()
			# Show furniture catalog to select new item
			furniture_catalog_ui.show()
		elif current_state == PlacementState.PAINTING:
			_exit_current_state()
			_enter_placing_mode()
			furniture_catalog_ui.show()
		else:
			furniture_catalog_ui.show() # If state is INSPECTING - Open Furniture Catalog
			_enter_placing_mode()
		return
		
	# 3: Crop Catalog Toggle
	if Input.is_action_just_pressed("crop_catalog"):
		floor_catalog_ui.hide()
		furniture_catalog_ui.hide()
		if crop_catalog_ui.visible:
			return
		elif current_state == PlacementState.PLACING:
			_exit_current_state()
			_enter_placing_mode()
			crop_catalog_ui.show()
		elif current_state == PlacementState.PAINTING:
			_exit_current_state()
			_enter_placing_mode()
			crop_catalog_ui.show()
		else:
			crop_catalog_ui.show()
			_enter_placing_mode()
		return
		
	# ESC: Cancel only
	if Input.is_action_just_pressed("ui_cancel"):
		furniture_catalog_ui.hide()
		floor_catalog_ui.hide()
		crop_catalog_ui.hide()
		if current_state != PlacementState.INSPECTING:
			_exit_current_state()
		return
		
	# LMB: Place or Paint
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if current_state == PlacementState.PLACING:
				_try_place_item()
		# RMB:
		elif mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
			if current_state == PlacementState.INSPECTING:
				_try_remove_item()
		
# State Transitions

func _enter_placing_mode() -> void:
	current_state = PlacementState.PLACING
	# Ghost stays hidden until an item is selected!
	_ghost.z_index = 1000
	_update_hotkey_hud()


func _enter_painting_mode() -> void:
	current_state = PlacementState.PAINTING
	_update_hotkey_hud()


## Single exit point for all active states.
## Any cleanup that must happen on state exit goes here!
func _exit_current_state() -> void:
	current_state = PlacementState.INSPECTING
	_active_item = null
	_active_floor = null
	_ghost.modulate.a = 0.0
	_ghost.z_index = 1
	_ghost.texture = null
	_update_hotkey_hud()
	
	
# Catalog Selection

func _on_furniture_item_selected(furniture_item: FurnitureItem) -> void:
	_active_item = furniture_item
	_ghost.texture = furniture_item.texture
	_ghost.modulate.a = 0.6
	_update_hotkey_hud()

	
func _on_floor_tile_selected(tile: FloorData) -> void:
	_active_floor = tile
	_ghost.texture = tile.preview
	_ghost.modulate.a = 0.6
	_update_hotkey_hud()
	

func _on_crop_selected(crop: CropData) -> void:
	_active_item = crop
	_ghost.texture = crop.texture
	_ghost.modulate.a = 0.6
	_update_hotkey_hud()

	
# Painting

func _paint_tile_at(grid_pos: Vector2i) -> void:
	if floor_layer.get_cell_source_id(grid_pos) == -1:
		return
		
	paint_layer.set_cell(grid_pos, _active_floor.source_id, _active_floor.atlas_coords)
	_painted_cells[grid_pos] = _active_floor.id
	GameEvents.floor_painted.emit(grid_pos, _active_floor.id)
	
	
# Placement

## Returns true if the grid position overlaps an unbuildable zone (Physics Layer 5)
func _is_unbuildable(grid_pos: Vector2i) -> bool:
	var world_pos: Vector2 = floor_layer.map_to_local(grid_pos)
	var space_state: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var query: PhysicsPointQueryParameters2D = PhysicsPointQueryParameters2D.new()
	
	query.position = world_pos
	query.collision_mask = 16 # Layer 5 = unbuildable zones.
	query.collide_with_areas = true
	query.collide_with_bodies = false
	return not space_state.intersect_point(query).is_empty()
	

func _try_place_item() -> void:
	if _active_item == null:
		return
	var grid_pos: Vector2i = _get_mouse_grid_pos()
	if _furniture_cells.has(grid_pos) or _crop_cells.has(grid_pos):
		return
	# Prevent placement outside painted floor tiles
	if floor_layer.get_cell_source_id(grid_pos) == -1:
		return
	if _is_unbuildable(grid_pos):
		return
	if _active_item is CropData:
		_plant_crop_at(grid_pos)
	else:
		_place_furniture_at(grid_pos)
	
	
func _try_remove_item() -> void:
	var grid_pos: Vector2i = _get_mouse_grid_pos()
	var node_name: String = "Placed_%d_%d" % [grid_pos.x, grid_pos.y]
	var node: Node = _placed.get_node_or_null(node_name)
	if node == null:
		return # Nothing placed here!
		
	var item_id: String = ""
	if _furniture_cells.has(grid_pos):
		item_id = _furniture_cells[grid_pos]
		_furniture_cells.erase(grid_pos)
	elif _crop_cells.has(grid_pos):
		item_id = _crop_cells[grid_pos]
		_crop_cells.erase(grid_pos)
		
	node.queue_free()
	GameEvents.item_removed.emit(item_id, grid_pos)
	print("WorldManager: Removed '%s' at '%s'" % [item_id, grid_pos])
	
	
func _place_furniture_at(grid_pos: Vector2i) -> void:
	var world_pos: Vector2 = floor_layer.map_to_local(grid_pos)
	
	var body: StaticBody2D = StaticBody2D.new()
	var sprite: Sprite2D = Sprite2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var rect: RectangleShape2D = RectangleShape2D.new()
	
	sprite.texture = _active_item.texture
	rect.size = _active_item.texture.get_size()
	shape.shape = rect
	
	body.add_child(sprite)
	body.add_child(shape)
	
	var obstacle: NavigationObstacle2D = NavigationObstacle2D.new()
	obstacle.radius = 16.0
	body.add_child(obstacle)
	body.z_index = int(world_pos.y) # Depth sort characters
	
	body.position = world_pos
	body.name = "Placed_%d_%d" % [grid_pos.x, grid_pos.y]
	
	_placed.add_child(body)
	_furniture_cells[grid_pos] = _active_item.id
	
	GameEvents.item_placed.emit(_active_item.id, grid_pos)
	print("WorldManager: Placed '%s' at %s" % [_active_item.id, grid_pos])
	
	
func _plant_crop_at(grid_pos: Vector2i) -> void:
	var world_pos: Vector2 = floor_layer.map_to_local(grid_pos)
	var crop_data: CropData = _active_item as CropData
	var plot: Node = preload("res://scenes/world/crop_plot.tscn").instantiate()
	plot.position = world_pos
	plot.name = "Placed_%d_%d" % [grid_pos.x, grid_pos.y]
	_placed.add_child(plot)
	plot.setup(crop_data)
	
	var obstacle: NavigationObstacle2D = NavigationObstacle2D.new()
	obstacle.radius = 16.0
	plot.add_child(obstacle)
	plot.z_index = int(world_pos.y)
	
	_crop_cells[grid_pos] = crop_data.id
	GameEvents.item_placed.emit(crop_data.id, grid_pos)
	print("WorldManager: planted '%s' at %s" % [crop_data.id, grid_pos])
	
	
# Lookup Helpers

# Find a FurnitureItem by id string.
func _find_furniture_item(id: String) -> FurnitureItem:
	if furniture_catalog_data == null:
		return
	for item: FurnitureItem in furniture_catalog_data.furniture_items:
		if item.id == id:
			return item
	return null
	
	
# Find a CropData by id string.
func _find_crop_data(id: String) -> CropData:
	if crop_catalog_data == null:
		return null
	for crop: CropData in crop_catalog_data.crops:
		if crop.id == id:
			return crop
	return null
	
	
# Find a FloorData by id string
func _find_floor_data(id: String) -> FloorData:
	if floor_catalog_data == null:
		return null
	for tile: FloorData in floor_catalog_data.tiles:
		if tile.id == id:
			return tile
	return null
	
	
# Hotkey Hud

func _update_hotkey_hud() -> void:
	if hotkey_hud == null:
		return
	var hints: Array[String] = []
	match current_state:
		PlacementState.INSPECTING:
			hints = [				
				"1: Floor Catalog",
				"2: Furniture Catalog",
				"3: Crop Catalog",
				"RMB: Remove"
			]
		PlacementState.PLACING:
			if _active_item == null:
				hints = [
					"Click Item to Select",
					"ESC: Cancel"
				]
			elif _active_item is CropData:
				hints = [
					"LMB: Plant",
					"3: Change Crop",
					"ESC: Cancel"
				]
			else:
				hints = [
					"LMB: Place",
					"2: Change Item",
					"ESC: Cancel"
				]
		PlacementState.PAINTING:
			if _active_floor == null:
				hints = [
					"Click Tile to Select",
					"ESC: Cancel"
				]
			else:
				hints = [
					"LMB: Paint",
					"1: Change Tile",
					"ESC: Cancel"
				]
	hotkey_hud.set_hints(hints)
	
	
# Saveable Contract

func get_save_id() -> String:
	return "world"
	
	
func save_data() -> Dictionary:
	var furniture: Array = []
	var crops: Array = []
	var paint: Array = []
	
	# Furniture
	for grid_pos: Vector2i in _furniture_cells:
		furniture.append({
			"id": _furniture_cells[grid_pos],
			"x": grid_pos.x,
			"y": grid_pos.y
		})
		
	# Crops
	for grid_pos: Vector2i in _crop_cells:
		var node_name: String = "Placed_%d_%d" % [grid_pos.x, grid_pos.y]
		var plot: Node = _placed.get_node_or_null(node_name)
		if plot == null:
			continue
		crops.append({
			"id": _crop_cells[grid_pos],
			"x": grid_pos.x,
			"y": grid_pos.y,
			"stage": plot.get_stage(),
			"days_elapsed": plot.get_days_elapsed()
		})
		
	# Painted Cells
	for grid_pos: Vector2i in _painted_cells:
		paint.append({
			"id": _painted_cells[grid_pos],
			"x": grid_pos.x,
			"y": grid_pos.y
		})
		
	return { "furniture": furniture, "crops": crops, "paint": paint }
	
	
func load_data(data: Dictionary) -> void:
	_exit_current_state()
	furniture_catalog_ui.hide()
	floor_catalog_ui.hide()
	crop_catalog_ui.hide()
	_clear_world()
	
	# Furniture
	for entry: Dictionary in data.get("furniture", []):
		var item: FurnitureItem = _find_furniture_item(entry["id"])
		if item == null:
			push_error("WorldManager: Unknown Furniture id '%s'" % entry["id"])
			continue
		var grid_pos: Vector2i = Vector2i(entry["x"], entry["y"])
		_active_item = item
		_place_furniture_at(grid_pos)
		_active_item = null
		
	# Crops
	for entry: Dictionary in data.get("crops", []):
		var crop: CropData = _find_crop_data(entry["id"])
		if crop == null:
			push_error("WorldManager: Unknown Crop id '%s'" % entry["id"])
			continue
		var grid_pos: Vector2i = Vector2i(entry["x"], entry["y"])
		_active_item = crop
		_plant_crop_at(grid_pos)
		_active_item = null
		
		# Restore the growth state after planting
		var node_name: String = "Placed_%d_%d" % [grid_pos.x, grid_pos.y]
		var plot: Node = _placed.get_node_or_null(node_name)
		if plot != null:
			plot.restore_state(entry.get("stage", 0), entry.get("days_elapsed", 0))
			
	# Painted Cells
	paint_layer.clear()
	for entry: Dictionary in data.get("paint", []):
		var tile: FloorData = _find_floor_data(entry["id"])
		if tile == null:
			push_error("WorldManager: Unknown Floor id '%s'" % entry["id"])
			continue
		var grid_pos: Vector2i = Vector2i(entry["x"], entry["y"])
		paint_layer.set_cell(grid_pos, tile.source_id, tile.atlas_coords)
		_painted_cells[grid_pos] = tile.id
		
	print("WorldManager: World Loaded!")
	
	
func _clear_world() -> void:
	for child: Node in _placed.get_children():
		child.free()
	_furniture_cells.clear()
	_crop_cells.clear()
	_painted_cells.clear()
