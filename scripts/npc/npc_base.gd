extends CharacterBody2D


# Constants

const HUNGER_PER_HOUR: float = 0.14 ## 5 or so hours NPC gets hungry
const HUNGER_RECOVERY_PER_HOUR: float = 0.75 ## -0.75/hr at food waypoint
const ENERGY_PER_HOUR: float = 0.06 ## Deplete in about 16 game hours
const ENERGY_PER_SLEEP_HOUR: float = 0.25 ## Restores fully in about 4 sleep hours
const NEED_THRESHOLD: float = 0.80 ## Critical level for hunger and energy


# Exports/Onreadys
@export var npc_data: NpcData = null

@onready var _sprite: Sprite2D = $Sprite2D
@onready var _nav: NavigationAgent2D = $NavigationAgent2D


# State Variables
var walk_speed: float = 60.0
var _current_state: NpcState = null
var hunger: float = 0.0
var energy: float = 1.0
var is_sleeping: bool = false
var _hungry_log_cooldown: float = 0.0


# Lifecycle for NPCs

func _ready() -> void:
	_nav.velocity_computed.connect(_on_velocity_computed)
	if npc_data != null:
		setup(npc_data)
	call_deferred("_start_state_machine")
	call_deferred("_set_initial_target")
	
	
func _set_initial_target() -> void:
	_nav.target_position = global_position
	
	
func _start_state_machine() -> void:
	## Check if the NPC should already be somewhere based on current time.
	var entry: ScheduleEntry = _get_current_schedule_entry()
	if entry != null:
		var destination: Vector2 = _find_waypoint(entry.waypoint_name)
		if destination != Vector2.ZERO:
			global_position = destination # Snap NPC to destination
			if entry.is_sleep_entry:
				_change_state(NpcSleepState.new())
			else:
				_change_state(NpcIdleState.new(false))
			return
	_change_state(NpcIdleState.new())
	
		
func setup(data: NpcData) -> void:
	npc_data = data
	walk_speed = data.walk_speed
	_sprite.texture = data.texture
	name = data.npc_id
	GameEvents.npc_spawned.emit(data.npc_id)
	if not data.schedule.is_empty():
		GameEvents.hour_passed.connect(_on_hour_passed)
	GameEvents.hour_passed.connect(_on_hour_passed_needs)
	print("NpcBase: '%s' ready!" % data.npc_name)
	
	
# Navigation
	
func set_target(target_pos: Vector2) -> void:
	_nav.target_position = target_pos


## Public Wrapper
## States call this to check if the NPC has arrived.
func is_nav_finished() -> bool:
	return _nav.is_navigation_finished()
	
	
# Schedule

func _on_hour_passed(hour: int) -> void:
	for entry: ScheduleEntry in npc_data.schedule:
		if entry.hour == hour:
			var destination: Vector2 = _find_waypoint(entry.waypoint_name)
			if destination != Vector2.ZERO:
				var arrive_state: NpcState = NpcSleepState.new()
				if entry.is_sleep_entry:
					arrive_state = NpcSleepState.new()
				else:
					arrive_state = NpcIdleState.new(false)
				## NpcIdleState(false = rest at destination, don't wander away)
				_change_state(NpcTravelState.new(destination, arrive_state))
			return
			
		
## Returns the schedule entry that should be active right now.
## Finds the most recent entry at or before current hour.
## Warps to last entry of the day if all entries are in the future.
func _get_current_schedule_entry() -> ScheduleEntry:
	if npc_data == null or npc_data.schedule.is_empty():
		return null
	var best: ScheduleEntry = null
	for entry: ScheduleEntry in npc_data.schedule:
		if entry.hour <= GameClock.hour:
			if best == null or entry.hour > best.hour:
				best = entry
	# No entry at or before now - warp to last scheduled entry of the day
	if best == null:
		for entry: ScheduleEntry in npc_data.schedule:
			if best == null or entry.hour > best.hour:
				best = entry
	
	return best
	
	
func _find_waypoint(waypoint_name: String) -> Vector2:
	for node: Node in get_tree().get_nodes_in_group("waypoints"):
		if node.name == waypoint_name:
			return (node as Node2D).global_position
			
	push_warning("NpcBase: Waypoint '%s' not found!" % waypoint_name)
	return Vector2.ZERO
	
# Needs

func _on_hour_passed_needs(hour: int) -> void:
	hunger = minf(hunger + HUNGER_PER_HOUR, 1.0)
	if _is_at_food_waypoint():
		hunger = maxf(hunger - HUNGER_RECOVERY_PER_HOUR, 0.0)
	if is_sleeping:
		energy = minf(energy + ENERGY_PER_SLEEP_HOUR, 1.0)
	else:
		energy = maxf(energy - ENERGY_PER_HOUR, 0.0)
	if _hungry_log_cooldown > 0.0:
		_hungry_log_cooldown -= 1.0
	print("NpcBase [%s] hour %d - hunger: %.2f energy: %.2f" % [name, hour, hunger, energy])
	
	
func _is_at_food_waypoint() -> bool:
	if npc_data == null or npc_data.food_waypoints.is_empty():
		return false
	for wp_name: String in npc_data.food_waypoints:
		var pos: Vector2 = _find_waypoint(wp_name)
		if pos == Vector2.ZERO:
			continue
		if global_position.distance_to(pos) <= 8.0 and not is_sleeping:
			return true
	return false
	
	
func _check_critical_needs() -> NpcState:
	if is_sleeping:
		return null
	if npc_data == null:
		return null
	if hunger >= NEED_THRESHOLD and not npc_data.food_waypoints.is_empty():
		var food_pos: Vector2 = _get_closest_waypoint(npc_data.food_waypoints)
		if food_pos != Vector2.ZERO:
			if _hungry_log_cooldown <= 0.0:
				print("NpcBase [%s] HUNGRY, redirecting to food!" % name)
				_hungry_log_cooldown = 5.0
			return NpcTravelState.new(food_pos, NpcRecoverState.new("hunger"))
	return null
		

func _get_closest_waypoint(waypoint_names: Array[String]) -> Vector2:
	var closest_pos: Vector2 = Vector2.ZERO
	var closest_dist: float = INF
	for wp_name: String in waypoint_names:
		var pos: Vector2 = _find_waypoint(wp_name)
		if pos == Vector2.ZERO:
			continue
		var dist: float = global_position.distance_to(pos)
		if dist < closest_dist:
			closest_dist = dist
			closest_pos = pos
	return closest_pos
	

func recover_need(need_key: String) -> void:
	match need_key:
		"hunger": hunger = 0.0
	GameEvents.npc_needs_updated.emit(name, hunger, energy)
	print("NpcBase [%s] recovered '%s' hunger: %.2f energy: %.2f" % [name, need_key, hunger, energy])
	

# State Machine
	
## Transitions to a new state: calls exit() on the old, enter() on the new.
func _change_state(new_state: NpcState) -> void:
	if _current_state != null:
		_current_state.exit(self)
	_current_state = new_state
	
	if _current_state != null:
		_current_state.enter(self)
		GameEvents.npc_state_changed.emit(name, _current_state.state_name())
	
	
# Physics

func _physics_process(delta: float) -> void:
	z_index = int(global_position.y)
	
	var time_scale: float = 60.0 / maxf(GameClock.seconds_per_minute, 0.1)
	
	# Tick the state machine. Transition if update() returns a NEW state
	if _current_state != null:
		var next_state: NpcState = _current_state.update(self, delta)
		if next_state != null:
			# Don't intercept if NPC is transitioning INTO recovery.
			# Hunger hasn't reset yet. Would replace recovery with travel
			var need_state: NpcState = _check_critical_needs()
			
			_change_state(need_state if need_state != null else next_state)
	
	if _nav.is_navigation_finished():
		velocity = Vector2.ZERO
		move_and_slide()
		return
		
	var next_pos: Vector2 = _nav.get_next_path_position()
	var direction: Vector2 = (next_pos - global_position).normalized()
	_nav.velocity = direction * walk_speed * time_scale


func _on_velocity_computed(safe_velocity: Vector2) -> void:
	velocity = safe_velocity
	move_and_slide()
