extends StaticBody2D


# Self-contained crop scene. Placed by WorldManager, grows autonomously.
# Connect to GameEvents.day_passed by tracking GameClock. 

@onready var _sprite: Sprite2D = $Sprite2D

var _crop_data: CropData = null
var _stage: int = 0 # Current growth stage index.
var _days_elapsed: int = 0 # Days accumulated toward next stage.


## Called by the WorldManager immediately after instancing.
func setup(crop_data: CropData) -> void:
	_crop_data = crop_data
	_sprite.texture = crop_data.texture
	
	
func _ready() -> void:
	if GameEvents.is_foundation_active("core"):
		GameEvents.day_passed.connect(_on_day_passed)
		
		
func _on_day_passed(_day: int) -> void:
	if _crop_data == null or _crop_data.growth_stages.is_empty():
		return # No crop_data at all or NO growth stages!
	if _stage >= _crop_data.growth_stages.size():
		return ## Fully grown! Nothing more to do!
		
	_days_elapsed += 1
	if _days_elapsed >= _crop_data.days_to_grow:
		_days_elapsed = 0
		_advance_stage()
		
		
func _advance_stage() -> void:
	_stage += 1
	if _stage < _crop_data.growth_stages.size():
		_sprite.texture = _crop_data.growth_stages[_stage - 1]
	else:
		# Final stage reached we need to show the last growth texture!
		_sprite.texture = _crop_data.growth_stages.back()
		print("CropPlot: '%s' is fully grown!" % _crop_data.id)
		
		
# Returns true if the crop has reached its final growth stage
func is_fully_grown() -> bool:
	if _crop_data == null:
		return false
	return _stage >= _crop_data.growth_stages.size()
		
		
# Returns the crop resoure ID for save serialization
func get_crop_id() -> String:
	if _crop_data == null:
		return ""
	return _crop_data.id
	
	
# Return the current growth stage index for save serialization
func get_stage() -> int:
	return _stage
	
	
# Return the days elapsed toward the next stage for save serialization
func get_days_elapsed() -> int:
	return _days_elapsed
	
	
# Restore the growth state on load. Called by the WorldManager after instancing
func restore_state(stage: int, days_elapsed: int) -> void:
	_stage = stage
	_days_elapsed = days_elapsed
	if _crop_data == null:
		return
	if _stage > 0 and _stage <= _crop_data.growth_stages.size():
		_sprite.texture = _crop_data.growth_stages[_stage - 1]
	elif stage > _crop_data.growth_stages.size():
		_sprite.texture = _crop_data.growth_stages.back()
	
