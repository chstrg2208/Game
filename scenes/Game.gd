extends Node3D

@export var track_segment_scene: PackedScene
@export var segment_length: float = 40.0
@export var initial_segments: int = 4
@export var obstacle_y_offset: float = 0.0

@onready var track_container: Node3D = $TrackContainer
@onready var player: CharacterBody3D = $Player

@onready var label_question: Label = $HUDCanvas/HUD/TopCenter/EquationPanel/Margin/VBox/LabelQuestion
@onready var label_score: Label = $HUDCanvas/HUD/TopLeft/StatsPanel/Margin/VBox/ScoreHBox/LabelScore
@onready var label_best: Label = $HUDCanvas/HUD/TopLeft/StatsPanel/Margin/VBox/BestHBox/LabelBest
@onready var label_lives: Label = $HUDCanvas/HUD/TopLeft/StatsPanel/Margin/VBox/LivesHBox/LabelLives

@onready var speed_bar: ProgressBar = $HUDCanvas/HUD/BottomCenter/TelemetryPanel/Margin/HBox/SpeedBar
@onready var label_speed_val: Label = $HUDCanvas/HUD/BottomCenter/TelemetryPanel/Margin/HBox/LabelSpeedVal

var spawned_segments: Array = []
var next_spawn_z: float = 0.0
var score_to_speed_multiplier: float = 0.35

func _ready() -> void:
	# Build initial track segment templates
	_prebuild_segment_resources()
	
	# Reset GameManager state
	GameManager.reset_game()
	
	# Connect signals
	GameManager.game_state_changed.connect(_on_game_state_changed)
	
	# Setup initial game world
	for i in range(initial_segments):
		_spawn_track_segment(i == 0) # Don't put obstacles on the very first segment
		
	# Synchronize UI values
	_on_game_state_changed()

func _physics_process(_delta: float) -> void:
	if player == null:
		return
		
	# Update telemetry bar
	speed_bar.value = player.forward_speed
	label_speed_val.text = "%.1f m/s" % player.forward_speed
	
	# Recycle segments based on player Z position
	# Player is running towards negative Z
	if player.global_position.z < next_spawn_z + (segment_length * 2.0):
		_spawn_track_segment(false)
		_recycle_old_segments()

func _prebuild_segment_resources() -> void:
	# Dynamically load the GateObstacle scene so we can spawn it on segments
	track_segment_scene = load("res://scenes/GateObstacle.tscn")

func _spawn_track_segment(is_empty: bool) -> void:
	# In this infinite runner, a segment is a block of track.
	# We construct it dynamically using CSG elements to avoid external asset loading.
	var segment_node = Node3D.new()
	segment_node.name = "TrackSegment_%.0f" % abs(next_spawn_z)
	track_container.add_child(segment_node)
	segment_node.global_position = Vector3(0, 0, next_spawn_z)
	
	# 1. Floor
	var floor_csg = CSGBox3D.new()
	floor_csg.size = Vector3(12.0, 0.2, segment_length)
	floor_csg.transform.origin = Vector3(0, -0.1, -segment_length / 2.0)
	floor_csg.use_collision = true
	floor_csg.collision_layer = 1
	floor_csg.collision_mask = 2
	
	# Sleek dark tech grid look (made brighter for visibility)
	var floor_mat = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.2, 0.2, 0.28)
	floor_mat.roughness = 0.5
	floor_csg.material = floor_mat
	segment_node.add_child(floor_csg)
	
	# 2. Left side rail (Neon Cyan glow)
	var left_rail = CSGBox3D.new()
	left_rail.size = Vector3(0.3, 0.6, segment_length)
	left_rail.transform.origin = Vector3(-6.15, 0.2, -segment_length / 2.0)
	var rail_mat_left = StandardMaterial3D.new()
	rail_mat_left.albedo_color = Color(0.0, 0.8, 1.0)
	rail_mat_left.emission_enabled = true
	rail_mat_left.emission = Color(0.0, 0.8, 1.0)
	rail_mat_left.emission_energy_multiplier = 2.0
	left_rail.material = rail_mat_left
	segment_node.add_child(left_rail)
	
	# 3. Right side rail (Neon Pink glow)
	var right_rail = CSGBox3D.new()
	right_rail.size = Vector3(0.3, 0.6, segment_length)
	right_rail.transform.origin = Vector3(6.15, 0.2, -segment_length / 2.0)
	var rail_mat_right = StandardMaterial3D.new()
	rail_mat_right.albedo_color = Color(1.0, 0.0, 0.5)
	rail_mat_right.emission_enabled = true
	rail_mat_right.emission = Color(1.0, 0.0, 0.5)
	rail_mat_right.emission_energy_multiplier = 2.0
	right_rail.material = rail_mat_right
	segment_node.add_child(right_rail)
	
	# 4. Obstacle placement
	if not is_empty and track_segment_scene:
		var obstacle = track_segment_scene.instantiate()
		segment_node.add_child(obstacle)
		# Place obstacle in the middle of the segment
		obstacle.transform.origin = Vector3(0, obstacle_y_offset, -segment_length / 2.0)
		
		# Generate math problem and setup the obstacle
		var problem_data = GameManager.generate_math_problem()
		obstacle.setup(problem_data)
		
	# Move spawn anchor forward (negative Z)
	next_spawn_z -= segment_length
	spawned_segments.append(segment_node)

func _recycle_old_segments() -> void:
	# Keep only the closest 5 segments to prevent memory leaks
	while spawned_segments.size() > 5:
		var old_segment = spawned_segments.pop_front()
		if is_instance_valid(old_segment):
			old_segment.queue_free()

func _on_game_state_changed() -> void:
	# Sync score
	label_score.text = str(GameManager.score)
	label_best.text = str(GameManager.high_score)
	
	# Sync lives with hearts
	var heart_string = ""
	for i in range(GameManager.lives):
		heart_string += "❤"
	if heart_string == "":
		heart_string = "CRITICAL"
	label_lives.text = heart_string
	
	# Sync equations
	label_question.text = GameManager.active_question
	
	# Pulse animation on equation update
	var tween = create_tween()
	tween.tween_property(label_question, "scale", Vector2(1.15, 1.15), 0.15)
	tween.tween_property(label_question, "scale", Vector2(1.0, 1.0), 0.15)
	
	# Dynamically adjust player speed based on score
	if player:
		player.target_forward_speed = player.base_speed + (GameManager.score * score_to_speed_multiplier)
