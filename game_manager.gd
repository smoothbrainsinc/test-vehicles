extends Node

## Global Game Manager - Handles vehicle selection and spawning
## Automatically scans vehicles folder for .tscn files

# ============ LANE POSITIONS ============
const RIGHT_LANE_POSITION = Vector3(3.0, 0.5, -403.0)
const LEFT_LANE_POSITION = Vector3(-3.0, 0.5, -403.0)

# ============ CONTROLLER SCRIPT PATHS ============
const PLAYER_CONTROLLER_PATH = "res://CarController.gd"
const NPC_CONTROLLER_PATH = "res://NPCSedan.gd"

# ============ VEHICLE FOLDER ============
const VEHICLES_FOLDER = "res://vehicles/"

# ============ VEHICLE DATA ============
var available_vehicles = []
var player_car_data = {}
var npc_car_data = {}
var player_lane = "right"  # Default: player on right, NPC on left

func _ready():
	print("[GameManager] Initializing...")
	discover_vehicles()

func discover_vehicles():
	"""Automatically scan vehicles folder for .tscn files and extract their stats"""
	available_vehicles.clear()
	
	var dir = DirAccess.open(VEHICLES_FOLDER)
	if not dir:
		push_error("[GameManager] Cannot open vehicles folder: " + VEHICLES_FOLDER)
		# Fallback to hardcoded list if folder doesn't exist
		use_fallback_vehicles()
		return
	
	print("[GameManager] Scanning folder: %s" % VEHICLES_FOLDER)
	
	dir.list_dir_begin()
	var file_name = dir.get_next()
	
	while file_name != "":
		# Only process .tscn files, skip backups and temp files
		if file_name.ends_with(".tscn") and not file_name.begins_with("."):
			var full_path = VEHICLES_FOLDER + file_name
			
			# Verify file actually exists
			if FileAccess.file_exists(full_path):
				var vehicle_data = load_vehicle_data(full_path, file_name)
				
				if vehicle_data and not vehicle_data.is_empty():
					available_vehicles.append(vehicle_data)
					print("  ✓ Found: %s (Mass: %.0fkg, Engine: %.0fN)" % [
						vehicle_data["display_name"],
						vehicle_data["stats"]["mass"],
						vehicle_data["stats"]["engine_force"]
					])
		
		file_name = dir.get_next()
	
	dir.list_dir_end()
	
	if available_vehicles.is_empty():
		print("[GameManager] No vehicles found in folder, using fallback list")
		use_fallback_vehicles()
	else:
		print("[GameManager] Total vehicles discovered: %d" % available_vehicles.size())

func use_fallback_vehicles():
	"""Fallback vehicle list if scanning fails"""
	available_vehicles = [
		{
			"name": "sedan",
			"display_name": "Street Sedan",
			"scene_path": "res://vehicles/sedan.tscn",
			"stats": {
				"mass": 1500.0,
				"engine_force": 10000.0,
				"speed": 75,
				"acceleration": 65
			}
		},
		{
			"name": "real_drag",
			"display_name": "Drag Racer",
			"scene_path": "res://vehicles/real_drag.tscn",
			"stats": {
				"mass": 1200.0,
				"engine_force": 15000.0,
				"speed": 95,
				"acceleration": 90
			}
		}
	]
	print("[GameManager] Loaded %d fallback vehicles" % available_vehicles.size())

func load_vehicle_data(scene_path: String, file_name: String) -> Dictionary:
	"""Load vehicle metadata from JSON file or use defaults - NO scene loading"""
	
	var vehicle_name = file_name.get_basename()
	var display_name = vehicle_name.capitalize()
	var stats = {}
	
	# Try to load JSON metadata file first
	var json_path = VEHICLES_FOLDER + vehicle_name + ".json"
	if FileAccess.file_exists(json_path):
		var json_file = FileAccess.open(json_path, FileAccess.READ)
		if json_file:
			var json_text = json_file.get_as_text()
			json_file.close()
			
			var json = JSON.new()
			var parse_result = json.parse(json_text)
			
			if parse_result == OK:
				var data = json.data
				if data is Dictionary:
					if "display_name" in data:
						display_name = data["display_name"]
					
					stats = {
						"mass": data.get("mass", 1500.0),
						"engine_force": data.get("engine_force", 10000.0),
						"speed": data.get("speed", 75),
						"acceleration": data.get("acceleration", 65)
					}
					print("    [JSON] Loaded from %s.json" % vehicle_name)
			else:
				push_error("[GameManager] Failed to parse JSON: " + json_path)
	
	# Fallback to name-based heuristics if no JSON
	if stats.is_empty():
		stats = get_default_stats_for_vehicle(vehicle_name)
		print("    [AUTO] Generated stats for %s" % vehicle_name)
	
	# Validate scene exists
	if not FileAccess.file_exists(scene_path):
		push_error("[GameManager] Scene file missing: " + scene_path)
		return {}
	
	return {
		"name": vehicle_name,
		"display_name": display_name,
		"scene_path": scene_path,
		"stats": stats
	}

func get_default_stats_for_vehicle(vehicle_name: String) -> Dictionary:
	"""Get default stats based on vehicle name/type"""
	var name_lower = vehicle_name.to_lower()
	
	# Check for keywords in name to guess vehicle type
	if "drag" in name_lower or "racer" in name_lower or "fast" in name_lower:
		return {
			"mass": 1200.0,
			"engine_force": 15000.0,
			"speed": 95,
			"acceleration": 90
		}
	elif "truck" in name_lower or "buckit" in name_lower:
		return {
			"mass": 1000.0,
			"engine_force": 12000.0,
			"speed": 70,
			"acceleration": 60
		}
	elif "sedan" in name_lower or "jenny" in name_lower:
		return {
			"mass": 5500.0,
			"engine_force": 10000.0,
			"speed": 75,
			"acceleration": 65
		}
	else:
		# Generic defaults
		return {
			"mass": 1500.0,
			"engine_force": 10000.0,
			"speed": 75,
			"acceleration": 70
		}

func find_vehicle_body(node: Node) -> VehicleBody3D:
	"""Recursively find VehicleBody3D in node tree"""
	if node is VehicleBody3D:
		return node
	
	for child in node.get_children():
		var result = find_vehicle_body(child)
		if result:
			return result
	
	return null

func get_available_vehicles() -> Array:
	"""Return list of available vehicles for selection screen"""
	return available_vehicles

func spawn_vehicle(vehicle_data: Dictionary, is_player: bool) -> VehicleBody3D:
	"""Spawn a vehicle and attach the correct controller script"""

	if not vehicle_data.has("scene_path"):
		push_error("[GameManager] Invalid vehicle data - missing scene_path")
		return null

	var scene_path = vehicle_data["scene_path"]
	print("[GameManager] Attempting to load: %s" % scene_path)

	# Check if file exists
	if not FileAccess.file_exists(scene_path):
		push_error("[GameManager] Vehicle scene file does not exist: " + scene_path)
		return null

	var vehicle_scene = load(scene_path)
	if not vehicle_scene:
		push_error("[GameManager] Failed to load vehicle scene: " + scene_path)
		return null

	var vehicle_root = vehicle_scene.instantiate()
	if not vehicle_root:
		push_error("[GameManager] Failed to instantiate vehicle")
		return null
	
	# Find the VehicleBody3D (might be root or child)
	var vehicle: VehicleBody3D = find_vehicle_body(vehicle_root)
	if not vehicle:
		push_error("[GameManager] No VehicleBody3D found in scene!")
		vehicle_root.queue_free()
		return null

	# Set position based on player lane choice
	if is_player:
		vehicle.position = RIGHT_LANE_POSITION if player_lane == "right" else LEFT_LANE_POSITION
	else:
		vehicle.position = LEFT_LANE_POSITION if player_lane == "right" else RIGHT_LANE_POSITION

	# Determine which lane this vehicle is actually in
	var actual_lane = "left" if vehicle.position.x > 0 else "right"

	# ADD VEHICLE TO CORRECT GROUP FOR TIMING SYSTEM
	vehicle.add_to_group(actual_lane + "_vehicle")
	
	if is_player:
		vehicle.add_to_group("player_vehicle")
	else:
		vehicle.add_to_group("npc_vehicle")

	# Attach the appropriate controller script
	var controller_path = PLAYER_CONTROLLER_PATH if is_player else NPC_CONTROLLER_PATH
	print("[GameManager] Loading controller: %s" % controller_path)

	if not FileAccess.file_exists(controller_path):
		push_error("[GameManager] Controller script does not exist: " + controller_path)
		return null

	var controller_script = load(controller_path)
	if controller_script:
		vehicle.set_script(controller_script)
	else:
		push_error("[GameManager] Failed to load controller script: " + controller_path)
		return null

	# Configure the vehicle BEFORE applying stats
	vehicle.is_player_controlled = is_player
	vehicle.vehicle_name = vehicle_data["name"]

	# Apply stats if the vehicle has the method
	if vehicle.has_method("apply_car_stats"):
		vehicle.apply_car_stats(vehicle_data["stats"])
	else:
		push_error("[GameManager] Vehicle missing apply_car_stats method!")

	print("[GameManager] Successfully spawned %s as %s in %s lane (group: %s_vehicle)" % [
		vehicle_data["name"],
		"PLAYER" if is_player else "NPC",
		actual_lane.to_upper(),
		actual_lane
	])

	return vehicle

func set_player_lane(lane: String):
	"""Set which lane the player will race in"""
	if lane in ["left", "right"]:
		player_lane = lane
		print("[GameManager] Player lane set to: %s" % lane.to_upper())
	else:
		push_error("Invalid lane: " + lane)

func get_player_lane() -> String:
	return player_lane
