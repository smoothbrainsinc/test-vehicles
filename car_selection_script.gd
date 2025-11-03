extends Node

# Currently selected cars (indices into GameManager's vehicle list)
var player_car_index = 0
var npc_car_index = 1

# References to UI elements
@onready var player_car_label = $Control/VBoxContainer/PlayerPanel/VBoxContainer/CarName
@onready var player_stats_label = $Control/VBoxContainer/PlayerPanel/VBoxContainer/Stats
@onready var npc_car_label = $Control/VBoxContainer/NPCPanel/VBoxContainer/CarName
@onready var npc_stats_label = $Control/VBoxContainer/NPCPanel/VBoxContainer/Stats

func _ready():
	# Make sure GameManager has discovered vehicles
	var available_cars = GameManager.get_available_vehicles()
	
	if available_cars.is_empty():
		push_error("No vehicles found! Cannot show car selection.")
		return
	
	# Initialize indices
	if npc_car_index >= available_cars.size():
		npc_car_index = 0
	
	update_car_displays()

func update_car_displays():
	var available_cars = GameManager.get_available_vehicles()
	
	if available_cars.is_empty():
		return
	
	# Update player car display
	var player_car = available_cars[player_car_index]
	player_car_label.text = player_car["display_name"]
	player_stats_label.text = "Speed: %d\nAcceleration: %d" % [
		player_car["stats"]["speed"], 
		player_car["stats"]["acceleration"]
	]
	
	# Update NPC car display
	var npc_car = available_cars[npc_car_index]
	npc_car_label.text = npc_car["display_name"]
	npc_stats_label.text = "Speed: %d\nAcceleration: %d" % [
		npc_car["stats"]["speed"], 
		npc_car["stats"]["acceleration"]
	]

# Player car selection
func _on_player_prev_pressed():
	var available_cars = GameManager.get_available_vehicles()
	player_car_index = (player_car_index - 1 + available_cars.size()) % available_cars.size()
	update_car_displays()

func _on_player_next_pressed():
	var available_cars = GameManager.get_available_vehicles()
	player_car_index = (player_car_index + 1) % available_cars.size()
	update_car_displays()

# NPC car selection
func _on_npc_prev_pressed():
	var available_cars = GameManager.get_available_vehicles()
	npc_car_index = (npc_car_index - 1 + available_cars.size()) % available_cars.size()
	update_car_displays()

func _on_npc_next_pressed():
	var available_cars = GameManager.get_available_vehicles()
	npc_car_index = (npc_car_index + 1) % available_cars.size()
	update_car_displays()

# Start the race
func _on_start_race_pressed():
	var available_cars = GameManager.get_available_vehicles()
	
	# Store selections in GameManager using the CORRECT variable names
	GameManager.player_car_data = available_cars[player_car_index]
	GameManager.npc_car_data = available_cars[npc_car_index]
	
	print("[CarSelection] Player selected: ", GameManager.player_car_data["name"])
	print("[CarSelection] NPC selected: ", GameManager.npc_car_data["name"])
	
	# Change to race scene
	get_tree().change_scene_to_file("res://raceway.tscn")
