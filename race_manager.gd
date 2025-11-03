extends Node

## Race Manager - Spawns selected vehicles into the race

var player_vehicle: VehicleBody3D = null
var npc_vehicle: VehicleBody3D = null

func _ready():
	# Wait for scene to be ready
	await get_tree().process_frame
	
	# Check if cars were selected
	if GameManager.player_car_data.is_empty() or GameManager.npc_car_data.is_empty():
		print("[Race Manager] No cars selected, cannot start race")
		return
	
	spawn_selected_vehicles()

func spawn_selected_vehicles():
	"""Spawn the vehicles that were selected in car selection"""
	
	# Get the root node to add vehicles to
	var root = get_tree().current_scene
	
	# Spawn player vehicle
	player_vehicle = GameManager.spawn_vehicle(GameManager.player_car_data, true)
	if player_vehicle:
		root.add_child(player_vehicle)
		print("[Race Manager] Spawned player: %s" % GameManager.player_car_data["name"])
	else:
		push_error("[Race Manager] Failed to spawn player vehicle")
	
	# Spawn NPC vehicle
	npc_vehicle = GameManager.spawn_vehicle(GameManager.npc_car_data, false)
	if npc_vehicle:
		root.add_child(npc_vehicle)
		print("[Race Manager] Spawned NPC: %s" % GameManager.npc_car_data["name"])
	else:
		push_error("[Race Manager] Failed to spawn NPC vehicle")

func restart_race():
	"""Reset everything for a new race"""
	if player_vehicle and is_instance_valid(player_vehicle):
		player_vehicle.queue_free()
	if npc_vehicle and is_instance_valid(npc_vehicle):
		npc_vehicle.queue_free()
	
	# Respawn
	spawn_selected_vehicles()
