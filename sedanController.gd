extends VehicleBody3D

# Vehicle identification
@export var vehicle_name := "Truck"
@export var is_player_controlled := true

# Tunable parameters
@export var max_engine_force := 5000.0
@export var max_brake_force := 100.0
@export var max_steering := 0.5

# Car stats from selection
var car_stats = {}

# Racing state
var race_started := false
var can_move := false

func _ready():
	# Auto-register with timing system
	if is_player_controlled:
		add_to_group("right_vehicle")
		add_to_group("player_vehicle")
	else:
		add_to_group("left_vehicle")
		add_to_group("npc_vehicle")
	
	print("[%s] Registered as %s vehicle" % [vehicle_name, "RIGHT (Player)" if is_player_controlled else "LEFT (NPC)"])
	
	# Connect to start tree
	var start_tree = get_tree().get_first_node_in_group("start_tree")
	if start_tree:
		start_tree.green_light.connect(_on_green_light)

func _physics_process(_delta):
	# Only allow input for player-controlled vehicle
	if not is_player_controlled:
		return
	
	# Get input
	var accel = Input.get_action_strength("ui_up") - Input.get_action_strength("ui_down")
	var steer_input = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	var is_braking = Input.is_action_pressed("ui_select")
	
	# Don't allow movement until green light
	if not can_move:
		accel = 0.0
	
	# Apply to vehicle
	engine_force = max_engine_force * accel
	steering = -max_steering * steer_input
	brake = max_brake_force if is_braking else 0.0

func _on_green_light():
	can_move = true
	race_started = true
	print("[%s] GREEN LIGHT - GO!" % vehicle_name)

func get_vehicle_name() -> String:
	return vehicle_name

func reset_vehicle():
	can_move = false
	race_started = false
	engine_force = 0.0
	brake = max_brake_force
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO

func apply_car_stats(stats: Dictionary):
	car_stats = stats
	vehicle_name = stats.get("name", vehicle_name)
	var accel_multiplier = stats.get("acceleration", 70) / 70.0
	max_engine_force = max_engine_force * accel_multiplier * 1.2
	print("[%s] Stats applied" % vehicle_name)
