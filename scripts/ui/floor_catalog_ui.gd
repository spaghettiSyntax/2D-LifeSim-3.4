extends PanelContainer


signal tile_selected(floor_data: FloorData)

const BUTTON_SIZE: int = 48

@export var floor_catalog_data: FloorCatalogData

@onready var _grid: GridContainer = $VBoxContainer/ScrollContainer/GridContainer


func _ready() -> void:
	hide()
	if floor_catalog_data != null:
		_populate()
	else:
		push_error("FloorPaletteUI: No FloorCatalogData Assigned!")
		
		
func _populate() -> void:
	for tile: FloorData in floor_catalog_data.tiles:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
		btn.tooltip_text = tile.label
		btn.icon = tile.preview
		btn.expand_icon = true
		btn.pressed.connect(_on_tile_pressed.bind(tile))
		_grid.add_child(btn)
		
		
func _on_tile_pressed(tile: FloorData) -> void:
	tile_selected.emit(tile)
	hide()
