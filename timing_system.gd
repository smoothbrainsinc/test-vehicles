extends Node3D

## NHRA-Accurate Timing System
## Automatically detects vehicles by group membership

signal race_results(lane: String, data: Dictionary)

# Track measurements (in meters, converted from feet)
const FEET_TO_METERS = 0.3048
const TIMER_60FT = 60 * FEET_TO_METERS
const TIMER_330FT = 330 * FEET_TO_METERS
const TIMER_660FT = 660 * FEET_TO_METERS
const TIMER_1000FT = 1000 * FEET_TO_METERS
const SPEED_TRAP_DISTANCE = 10 * FEET_TO_METERS
const QUARTER_MILE = 402.336

# Timing data for each lane
var timing_data = {
	"left": _create_timing_data(),
	"right": _create_timing_data()
}

# Vehicle references - automatically populated
var vehicles = {
	"left": null,
	"right": null
}

# Timing state
var race_started = false
var green_light_time = 0.0
var start_positions = {}
var speed_trap_entry_time = {}
var start_tree

func _ready():
	add_to_group("timing_system")
	
	# Wait for vehicles to register
	await get_tree().process_frame
	find_vehicles()
	
	# Connect to start tree
	start_tree = get_tree().get_first_node_in_group("start_tree")
	if start_tree:
		start_tree.green_light.connect(_on_green_light)
		start_tree.tree_started.connect(_on_tree_started)
	
	print("[Timing] System initialized and ready")

func find_vehicles():
	"""Automatically find and register vehicles by group"""
	vehicles["left"] = get_tree().get_first_node_in_group("left_vehicle")
	vehicles["right"] = get_tree().get_first_node_in_group("right_vehicle")
	
	if vehicles["left"]:
		var left_name = vehicles["left"].get_vehicle_name() if vehicles["left"].has_method("get_vehicle_name") else vehicles["left"].name
		var left_pos = vehicles["left"].global_position
		print("[Timing] LEFT lane (X=%.1f): %s" % [left_pos.x, left_name])
	else:
		print("[Timing] WARNING: No left lane vehicle found")
	
	if vehicles["right"]:
		var right_name = vehicles["right"].get_vehicle_name() if vehicles["right"].has_method("get_vehicle_name") else vehicles["right"].name
		var right_pos = vehicles["right"].global_position
		print("[Timing] RIGHT lane (X=%.1f): %s" % [right_pos.x, right_name])
	else:
		print("[Timing] WARNING: No right lane vehicle found")

func _on_tree_started():
	reset_timing_data()
	
	# Store start positions for all vehicles
	for lane in ["left", "right"]:
		if vehicles[lane]:
			start_positions[lane] = vehicles[lane].global_position
	
	print("[Timing] Armed and ready...")

func _on_green_light():
	race_started = true
	green_light_time = Time.get_ticks_msec() / 1000.0
	print("[Timing] === RACE STARTED - CLOCK RUNNING ===")

func _physics_process(_delta):
	if not race_started:
		return
	
	update_vehicle_timing("left")
	update_vehicle_timing("right")

func update_vehicle_timing(lane: String):
	var vehicle = vehicles[lane]
	if not vehicle:
		return
	
	var data = timing_data[lane]
	if data["finished"]:
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	var distance = get_vehicle_distance(vehicle, lane)
	
	# Record reaction time (when vehicle moves)
	if not data["reaction_recorded"] and distance > 0.1:
		data["reaction_recorded"] = true
		data["reaction_time"] = current_time - green_light_time
		
		if data["reaction_time"] < 0:
			data["red_light"] = true
			if start_tree:
				start_tree.trigger_red_light(lane)
			print("[Timing] %s - RED LIGHT! RT: %.4f" % [lane.to_upper(), data["reaction_time"]])
		else:
			print("[Timing] %s - Reaction Time: %.4f" % [lane.to_upper(), data["reaction_time"]])
	
	# Check interval timers
	if not data["crossed_60ft"] and distance >= TIMER_60FT:
		data["crossed_60ft"] = true
		data["time_60ft"] = current_time - green_light_time
		print("[Timing] %s - 60ft: %.4f" % [lane.to_upper(), data["time_60ft"]])
	
	if not data["crossed_330ft"] and distance >= TIMER_330FT:
		data["crossed_330ft"] = true
		data["time_330ft"] = current_time - green_light_time
		print("[Timing] %s - 330ft: %.4f" % [lane.to_upper(), data["time_330ft"]])
	
	if not data["crossed_660ft"] and distance >= TIMER_660FT:
		data["crossed_660ft"] = true
		data["time_660ft"] = current_time - green_light_time
		print("[Timing] %s - 1/8 mile: %.4f" % [lane.to_upper(), data["time_660ft"]])
	
	if not data["crossed_1000ft"] and distance >= TIMER_1000FT:
		data["crossed_1000ft"] = true
		data["time_1000ft"] = current_time - green_light_time
		print("[Timing] %s - 1000ft: %.4f" % [lane.to_upper(), data["time_1000ft"]])
	
	# Speed trap
	var speed_trap_start = QUARTER_MILE - SPEED_TRAP_DISTANCE
	if not data["crossed_speed_trap"] and distance >= speed_trap_start:
		data["crossed_speed_trap"] = true
		speed_trap_entry_time[lane] = current_time
	
	# Finish line
	if distance >= QUARTER_MILE:
		data["finished"] = true
		data["elapsed_time"] = current_time - green_light_time
		
		# Calculate speed trap
		if lane in speed_trap_entry_time:
			var trap_time = current_time - speed_trap_entry_time[lane]
			if trap_time > 0:
				var speed_ms = SPEED_TRAP_DISTANCE / trap_time
				data["speed_mph"] = speed_ms * 2.23694
				data["speed_kmh"] = speed_ms * 3.6
		
		print_race_results(lane)

func get_vehicle_distance(vehicle: Node3D, lane: String) -> float:
	"""Calculate how far the vehicle has traveled from start"""
	if not lane in start_positions:
		start_positions[lane] = vehicle.global_position
	
	var start_pos = start_positions[lane]
	var current_pos = vehicle.global_position
	
	# Assuming Z axis is forward (change to X if your track runs along X axis)
	return abs(current_pos.z - start_pos.z)

func print_race_results(lane: String):
	var data = timing_data[lane]
	var vehicle = vehicles[lane]
	var vehicle_name = "Unknown"
	
	if vehicle and vehicle.has_method("get_vehicle_name"):
		vehicle_name = vehicle.get_vehicle_name()
	elif vehicle:
		vehicle_name = vehicle.name
	
	print("\n" + "=".repeat(50))
	print("=== %s LANE RESULTS - %s ===" % [lane.to_upper(), vehicle_name])
	print("=".repeat(50))
	
	if data["red_light"]:
		print("***** FOUL START - RED LIGHT *****")
	
	print("Reaction Time: %.4f sec" % data["reaction_time"])
	print("60 ft:         %.4f sec" % data["time_60ft"])
	print("330 ft:        %.4f sec" % data["time_330ft"])
	print("1/8 mile:      %.4f sec" % data["time_660ft"])
	print("1000 ft:       %.4f sec" % data["time_1000ft"])
	print("ET (1/4 mile): %.4f sec" % data["elapsed_time"])
	print("Speed:         %.2f MPH (%.2f KM/H)" % [data["speed_mph"], data["speed_kmh"]])
	print("=".repeat(50) + "\n")
	
	emit_signal("race_results", lane, data)

func reset_timing_data():
	race_started = false
	green_light_time = 0.0
	start_positions.clear()
	speed_trap_entry_time.clear()
	
	for lane in ["left", "right"]:
		timing_data[lane] = _create_timing_data()
	
	print("[Timing] Data reset")

func _create_timing_data() -> Dictionary:
	return {
		"reaction_time": 0.0,
		"elapsed_time": 0.0,
		"time_60ft": 0.0,
		"time_330ft": 0.0,
		"time_660ft": 0.0,
		"time_1000ft": 0.0,
		"speed_mph": 0.0,
		"speed_kmh": 0.0,
		"crossed_60ft": false,
		"crossed_330ft": false,
		"crossed_660ft": false,
		"crossed_1000ft": false,
		"crossed_speed_trap": false,
		"finished": false,
		"red_light": false,
		"reaction_recorded": false
	}

func get_winner() -> String:
	"""Determine race winner based on NHRA rules"""
	var left_data = timing_data["left"]
	var right_data = timing_data["right"]
	
	# Check for red lights (fouls)
	if left_data["red_light"] and not right_data["red_light"]:
		return "right"
	elif right_data["red_light"] and not left_data["red_light"]:
		return "left"
	elif left_data["red_light"] and right_data["red_light"]:
		return "both_fouled"
	
	# Winner is whoever crosses finish line first
	if left_data["finished"] and right_data["finished"]:
		if left_data["elapsed_time"] < right_data["elapsed_time"]:
			return "left"
		else:
			return "right"
	elif left_data["finished"]:
		return "left"
	elif right_data["finished"]:
		return "right"
	
	return "none"
