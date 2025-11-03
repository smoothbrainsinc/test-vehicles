extends VehicleBody3D
## Base vehicle script - attach to any drag racing vehicle
## Stats are set dynamically from car selection

# Vehicle identification
@export var vehicle_name := "Vehicle"
@export var is_player_controlled := true

# These will be SET by apply_car_stats - no defaults!
var max_engine_force := 0.0
var max_brake_force := 100.0
var max_steering := 0.5

# Car stats from selection (set by race scene)
var car_stats = {}

# Racing state
var race_started := false
var can_move := false

func _ready():
	print("[%s] Vehicle ready, waiting for stats..." % vehicle_name)
	
	# Connect to start tree
	var start_tree = get_tree().get_first_node_in_group("start_tree")
	if start_tree:
		start_tree.green_light.connect(_on_green_light)

func apply_car_stats(stats: Dictionary):
	"""Apply stats from car selection screen - THIS IS THE ONLY PLACE STATS ARE SET"""
	car_stats = stats
	
	# Get stats from dictionary
	var stat_mass = stats.get("mass", 1500.0)
	var stat_engine = stats.get("engine_force", 10000.0)
	var stat_speed = stats.get("speed", 85)
	var stat_accel = stats.get("acceleration", 70)
	
	# Apply directly - no multipliers, no hardcoded values
	mass = stat_mass
	max_engine_force = stat_engine
	max_brake_force = 100.0
	
	print("[%s] === STATS APPLIED ===" % vehicle_name)
	print("  Mass: %.0f kg" % mass)
	print("  Engine Force: %.0f N" % max_engine_force)
	print("  Speed Rating: %d" % stat_speed)
	print("  Accel Rating: %d" % stat_accel)
	print("  Is Player: %s" % is_player_controlled)

func _physics_process(_delta):
	# Only allow input for player-controlled vehicle
	if not is_player_controlled:
		return
	
	# Get input0.354
	var accel = Input.get_action_strength("ui_up") - Input.get_action_strength("ui_down")
	var steer_input = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	var is_braking = Input.is_action_pressed("ui_select")  # Space bar for brake
	
	# Don't allow movement until green light
	if not can_move:
		accel = 0.0
	
	# Apply to vehicle (uses built-in VehicleBody3D properties)
	engine_force = max_engine_force * accel
	steering = -max_steering * steer_input
	brake = max_brake_force if is_braking else 0.0

func _on_green_light():
	can_move = true
	race_started = true
	print("[%s] GREEN LIGHT - GO!" % vehicle_name)

func get_vehicle_name() -> String:
	return vehicle_name

# Call this to reset vehicle for new race
func reset_vehicle():
	can_move = false
	race_started = false
	engine_force = 0.0
	brake = max_brake_force
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
