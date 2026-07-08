extends PanelContainer


signal crop_selected(crop_data: CropData)

const BUTTON_SIZE: int = 48

@export var crop_catalog_data: CropCatalogData

@onready var _grid: GridContainer = $VBoxContainer/ScrollContainer/GridContainer


func _ready() -> void:
	hide()
	if crop_catalog_data != null:
		_populate()
	else:
		push_error("CropCatalogUI: No CropCatalogData Assigned!")
		

func _populate() -> void:
	for crop: CropData in crop_catalog_data.crops:
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(BUTTON_SIZE, BUTTON_SIZE)
		btn.tooltip_text = crop.label
		btn.icon = crop.texture
		btn.expand_icon = true
		btn.pressed.connect(_on_crop_pressed.bind(crop))
		_grid.add_child(btn)
		
		
func _on_crop_pressed(crop: CropData) -> void:
	crop_selected.emit(crop)
	hide()
