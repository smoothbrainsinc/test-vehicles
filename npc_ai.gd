
extends Node
## Simple NPC AI for drag racing
## Attach this as a child of the NPC vehicle

@export var reaction_time_min := 0.15  # Best possible reaction (pro driver)
@export var reaction_time_max := 0.30  # Worst reaction for this NPC
@export var throttle_smoothness := 0.95  # How smoothly NPC applies throttle (0.9-1.0)

var vehicle: VehicleBody3D
var can_race := true
var reaction_delay := 0.0
var throttle_amount := 0.0

func _ready():
	# Get parent vehicle
	vehicle = get_parent()
	print("[NPC AI] Parent is: ", vehicle.name if vehicle else "NONE")
	print("[NPC AI] Parent type: ", vehicle.get_class() if vehicle else "NONE")
	
	if not vehicle is VehicleBody3D:
		push_error("NPC_AI must be child of VehicleBody3D")
		return
	
	# Set random reaction time
	randomize()
	reaction_delay = randf_range(reaction_time_min, reaction_time_max)
	
	# Connect to start tree
	var start_tree = get_tree().get_first_node_in_group("start_tree")
	if start_tree:
		start_tree.green_light.connect(_on_green_light)
		print("[NPC AI] Connected to start_tree")
	else:
		print("[NPC AI] WARNING: No start_tree found!")
	
	print("[NPC AI] Ready - Reaction time: %.3f sec" % reaction_delay)

func _on_green_light():
	print("[NPC AI] GREEN LIGHT RECEIVED!")
	# Wait for reaction time, then start racing
	await get_tree().create_timer(reaction_delay).timeout
	can_race = true
	print("[NPC AI] NOW RACING! can_race = true")

func _physics_process(delta):
	if not can_race or not vehicle:
		return
	
	# Gradually apply full throttle (simulates human input)
	throttle_amount = move_toward(throttle_amount, 1.0, delta * 2.0)
	
	# Apply smooth throttle
	vehicle.engine_force = 5000.0 * throttle_amount * throttle_smoothness
	
	# Keep steering straight
	vehicle.steering = 0.0
	vehicle.brake = 0.0
	
	# Debug: print once per second to see if it's working
	if int(Time.get_ticks_msec() / 1000.0) != int((Time.get_ticks_msec() - delta * 1000) / 1000.0):
		print("[NPC AI] Throttle: %.2f, Engine: %.0f" % [throttle_amount, vehicle.engine_force])
	
func reset():
	can_race = false
	throttle_amount = 0.0
	reaction_delay = randf_range(reaction_time_min, reaction_time_max)
