extends CharacterBody3D

@export var base_forward_speed: float = 9.0
@export var strafe_speed: float = 8.0
@export var jump_velocity: float = 6.0
@export var mouse_sensitivity: float = 0.002

# Camera bob variables
@export var bob_freq: float = 2.4
@export var bob_amp: float = 0.06
var bob_timer: float = 0.0

# Camera tilt variables
@export var tilt_amount: float = 0.05
@export var tilt_speed: float = 8.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var headlight: SpotLight3D = $Head/SpotLight3D

# Expose speed variables for Game.gd telemetry HUD and speed controller
var base_speed: float = 9.0
var target_forward_speed: float = 9.0
var forward_speed: float = 9.0

# Get the gravity from the project settings to be synced with RigidBody nodes.
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

# Mouse rotation trackers
var rotation_x: float = 0.0
var rotation_y: float = 0.0

# Lane boundary limits (so player doesn't fall off the side of the runway)
var track_width_limit: float = 5.5

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	base_speed = base_forward_speed
	target_forward_speed = base_forward_speed
	forward_speed = base_forward_speed

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Update horizontal rotation (yaw) and vertical rotation (pitch)
		rotation_y -= event.relative.x * mouse_sensitivity
		rotation_x -= event.relative.y * mouse_sensitivity
		
		# Clamp vertical look (pitch)
		rotation_x = clamp(rotation_x, -deg_to_rad(75.0), deg_to_rad(75.0))
		
		# Clamp horizontal look (yaw) so player doesn't run backward and get lost
		rotation_y = clamp(rotation_y, -deg_to_rad(85.0), deg_to_rad(85.0))
		
		# Apply rotation to head
		head.rotation.x = rotation_x
		head.rotation.y = rotation_y

func _physics_process(delta: float) -> void:
	# Toggle mouse lock for menus
	if Input.is_action_just_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Apply gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
		if SoundManager:
			SoundManager.play_jump()

	# Get horizontal input (A/D or Arrows) and forward/backward input (W/S or Arrows)
	var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_backward")
	
	# Control forward speed via W/S (sprint / brake)
	var forward_factor = 1.0
	if input_dir.y < 0: # W is pressed
		forward_factor = 1.3
	elif input_dir.y > 0: # S is pressed
		forward_factor = 0.6
		
	# Calculate actual forward running speed
	forward_speed = target_forward_speed * forward_factor
	
	# Runner mechanics:
	# - Forward movement is locked along the global -Z axis
	# - Side-to-side strafe is along the global X axis
	velocity.z = -forward_speed
	velocity.x = input_dir.x * strafe_speed

	# Move the player
	move_and_slide()

	# Clamp player X position to stay on the track
	global_position.x = clamp(global_position.x, -track_width_limit, track_width_limit)

	# Apply camera effects
	apply_head_bob(delta, input_dir)
	apply_camera_tilt(delta, input_dir.x)

func apply_head_bob(delta: float, input_dir: Vector2) -> void:
	# Head bobbing based on movement
	if is_on_floor() and (abs(velocity.x) > 0.1 or abs(velocity.z) > 0.1):
		bob_timer += delta * velocity.length() * 0.4
		var new_y = sin(bob_timer) * bob_amp
		var new_x = cos(bob_timer / 2.0) * bob_amp * 0.5
		camera.position.y = lerp(camera.position.y, new_y, delta * 12.0)
		camera.position.x = lerp(camera.position.x, new_x, delta * 12.0)
	else:
		# Reset camera position when standing still or in the air
		bob_timer = 0.0
		camera.position.y = lerp(camera.position.y, 0.0, delta * 8.0)
		camera.position.x = lerp(camera.position.x, 0.0, delta * 8.0)

func apply_camera_tilt(delta: float, strafe_input: float) -> void:
	# Roll the camera slightly in the opposite direction of strafe to feel dynamic
	var target_roll = -strafe_input * tilt_amount
	camera.rotation.z = lerp(camera.rotation.z, target_roll, delta * tilt_speed)
	
	# Light tilt effect: headlight lags behind rotation slightly
	headlight.rotation.y = lerp(headlight.rotation.y, -strafe_input * 0.05, delta * 5.0)

func trigger_wrong_impact() -> void:
	# Play camera shake or visual reaction
	var shake_tween = create_tween()
	shake_tween.tween_property(camera, "position:x", 0.3, 0.05)
	shake_tween.tween_property(camera, "position:x", -0.3, 0.05)
	shake_tween.tween_property(camera, "position:x", 0.15, 0.05)
	shake_tween.tween_property(camera, "position:x", -0.15, 0.05)
	shake_tween.tween_property(camera, "position:x", 0.0, 0.05)
