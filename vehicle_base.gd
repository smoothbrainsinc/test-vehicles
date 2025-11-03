extends Node3D
## TRUE PHYSICS DEBUG - Shows actual forces and behavior from physics engine

@export var enabled := true
@export var show_wheel_forces := true
@export var label_offset := Vector3(3, 4, 0)

var vehicle: VehicleBody3D
var label_3d: Label3D
var wheel_force_arrows: Array[MeshInstance3D] = []
var center_of_mass_marker: MeshInstance3D

func _ready():
	# Wait a frame for vehicle to be fully ready
	await get_tree().process_frame
	
	vehicle = get_parent() as VehicleBody3D
	if not vehicle:
	#	push_error("VehicleDebugOverlay must be child of VehicleBody3D!")
		queue_free()  # Remove self if no valid parent
		return
	
	# Main data label
	label_3d = Label3D.new()
	label_3d.pixel_size = 0.007
	label_3d.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label_3d.position = label_offset
	label_3d.modulate = Color.YELLOW
	label_3d.outline_size = 4
	label_3d.outline_modulate = Color.BLACK
	add_child(label_3d)
	
	# Center of mass marker
	center_of_mass_marker = create_sphere(Color.RED, 0.15)
	add_child(center_of_mass_marker)
	
	# Create force arrows for each wheel
	if show_wheel_forces:
		for i in range(vehicle.get_child_count()):
			var wheel = vehicle.get_child(i) as VehicleWheel3D
			if wheel:
				var arrow = create_arrow(Color.CYAN)
				wheel.add_child(arrow)
				wheel_force_arrows.append(arrow)

func _process(_delta):
	if not enabled or not is_instance_valid(vehicle):
		return
	
	# Speed calculations
	var speed_kph = vehicle.linear_velocity.length() * 3.6
	var speed_mph = speed_kph * 0.621371
	var actual_velocity = vehicle.linear_velocity
	var actual_angular_vel = vehicle.angular_velocity
	
	# Build main display
	var text = ""
	text += "━━ ACTUAL PHYSICS DATA ━━\n"
	text += "SPEED: %.1f mph (%.1f kph)\n" % [speed_mph, speed_kph]
	text += "VEL: X:%.1f Y:%.1f Z:%.1f\n" % [actual_velocity.x, actual_velocity.y, actual_velocity.z]
	text += "ANG: X:%.2f Y:%.2f Z:%.2f\n" % [actual_angular_vel.x, actual_angular_vel.y, actual_angular_vel.z]
	text += "━━━━━━━━━━━━━━━━━━━━\n"
	text += "INPUTS:\n"
	text += "  Engine: %.0fN | Brake: %.0fN\n" % [vehicle.engine_force, vehicle.brake]
	text += "  Steering: %.2f\n" % vehicle.steering
	text += "━━━━━━━━━━━━━━━━━━━━\n"
	
	# Wheel analysis
	var wheel_idx = 0
	var total_grip = 0.0
	var grounded_wheels = 0
	var wheel_data_text = ""
	
	for i in range(vehicle.get_child_count()):
		var wheel = vehicle.get_child(i) as VehicleWheel3D
		if wheel:
			var contact = wheel.is_in_contact()
			var rpm = wheel.get_rpm()
			var skid = wheel.get_skidinfo()
			
			wheel_data_text += "W%d: " % (wheel_idx + 1)
			
			if contact:
				grounded_wheels += 1
				total_grip += skid
				
				var contact_point = wheel.get_contact_point()
				@warning_ignore("unused_variable")
				var contact_normal = wheel.get_contact_normal()
				var wheel_pos = wheel.global_position
				var suspension_compression = wheel_pos.distance_to(contact_point)
				
				wheel_data_text += "RPM:%.0f GRIP:%.0f%% " % [rpm, skid * 100]
				wheel_data_text += "SUSP:%.2fm ✓\n" % suspension_compression
				
				# Visual force arrow
				if wheel_idx < wheel_force_arrows.size():
					var arrow = wheel_force_arrows[wheel_idx]
					arrow.visible = true
					var slip_amount = 1.0 - skid
					arrow.scale.y = 0.5 + (slip_amount * 2.0)
					# Change material color instead of modulate
					var mat = arrow.material_override as StandardMaterial3D
					if mat:
						var new_color = Color.GREEN.lerp(Color.RED, slip_amount)
						mat.albedo_color = new_color
						mat.emission = new_color
			else:
				wheel_data_text += "AIRBORNE ✗\n"
				if wheel_idx < wheel_force_arrows.size():
					wheel_force_arrows[wheel_idx].visible = false
			
			wheel_idx += 1
	
	text += wheel_data_text
	text += "━━━━━━━━━━━━━━━━━━━━\n"
	
	if grounded_wheels > 0:
		var avg_grip = (total_grip / grounded_wheels) * 100
		text += "AVG GRIP: %.0f%%\n" % avg_grip
		if avg_grip < 80:
			text += "⚠ WHEEL SLIP DETECTED\n"
	else:
		text += "⚠ NO GROUND CONTACT\n"
	
	text += "GROUNDED: %d/4 wheels\n" % grounded_wheels
	text += "MASS: %.0fkg\n" % vehicle.mass
	
	label_3d.text = text
	
	# Update center of mass marker
	if vehicle.center_of_mass:
		center_of_mass_marker.position = vehicle.center_of_mass
		center_of_mass_marker.visible = true
	else:
		center_of_mass_marker.visible = false

func create_arrow(color: Color) -> MeshInstance3D:
	var mesh_instance = MeshInstance3D.new()
	var shaft = CylinderMesh.new()
	shaft.height = 1.0
	shaft.top_radius = 0.08
	shaft.bottom_radius = 0.08
	
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy = 0.8
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	mesh_instance.mesh = shaft
	mesh_instance.material_override = material
	mesh_instance.position = Vector3(0, -0.5, 0)
	
	return mesh_instance

func create_sphere(color: Color, size: float) -> MeshInstance3D:
	var mesh_instance = MeshInstance3D.new()
	var sphere = SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2
	
	var material = StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy = 1.0
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	
	mesh_instance.mesh = sphere
	mesh_instance.material_override = material
	
	return mesh_instance

func toggle_debug():
	enabled = !enabled
	visible = enabled

func _input(event):
	if event is InputEventKey and event.pressed and event.keycode == KEY_D:
		toggle_debug()
		print("[Debug] Physics Overlay: %s" % ("ON" if enabled else "OFF"))
