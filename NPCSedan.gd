extends VehicleBody3D
## NPC vehicle controller - uses same stat system as player

# Vehicle identification
@export var vehicle_name := "NPC_Vehicle"
@export var is_player_controlled := false

# These will be SET by apply_car_stats - no defaults!
var max_engine_force := 0.0
var max_brake_force := 0.0
var max_steering := 0.5

# NPC behavior
@export var reaction_time_min := 0.15
@export var reaction_time_max := 0.30
var reaction_delay := 0.2

# Car stats from selection
var car_stats = {}

# Racing state
var race_started := false
var can_move := false
var reaction_timer := 0.0
var waiting_for_reaction := false

func _ready():
	print("[%s] NPC Vehicle ready, waiting for stats..." % vehicle_name)
	
	# Randomize reaction time
	randomize()
	reaction_delay = randf_range(reaction_time_min, reaction_time_max)
	
	# Connect to start tree
	var start_tree = get_tree().get_first_node_in_group("start_tree")
	if start_tree:
		start_tree.green_light.connect(_on_green_light)

func apply_car_stats(stats: Dictionary):
	"""Apply stats from car selection screen - IDENTICAL to player controller"""
	car_stats = stats
	
	# Get stats from dictionary
	var stat_mass = stats.get("mass", 1500.0)
	var stat_engine = stats.get("engine_force", 10000.0)
	var stat_speed = stats.get("speed", 85)
	var stat_accel = stats.get("acceleration", 70)
	
	# Apply directly - SAME as player
	mass = stat_mass
	max_engine_force = stat_engine
	max_brake_force = 100.0
	
	print("[%s] === NPC STATS APPLIED ===" % vehicle_name)
	print("  Mass: %.0f kg" % mass)
	print("  Engine Force: %.0f N" % max_engine_force)
	print("  Speed Rating: %d" % stat_speed)
	print("  Accel Rating: %d" % stat_accel)
	print("  Reaction Time: %.3f sec" % reaction_delay)

func _physics_process(delta):
	# NPC logic only
	if is_player_controlled:
		return
	
	# Handle reaction time delay
	if waiting_for_reaction:
		reaction_timer += delta
		if reaction_timer >= reaction_delay:
			waiting_for_reaction = false
			can_move = true
			print("[%s] Reaction complete - MOVING!" % vehicle_name)
	
	# Drive if allowed
	if can_move:
		# Full throttle, straight ahead
		engine_force = max_engine_force * 0.98  # Slightly less than max for realism
		steering = 0.0
		brake = 0.0
	else:
		engine_force = 0.0
		brake = 0.0

func _on_green_light():
	race_started = true
	waiting_for_reaction = true
	reaction_timer = 0.0
	print("[%s] GREEN LIGHT - Waiting %.3fs (reaction time)..." % [vehicle_name, reaction_delay])

func get_vehicle_name() -> String:
	return vehicle_name

func reset_vehicle():
	can_move = false
	race_started = false
	waiting_for_reaction = false
	reaction_timer = 0.0
	engine_force = 0.0
	brake = max_brake_force
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	
	# New random reaction time
	reaction_delay = randf_range(reaction_time_min, reaction_time_max)
