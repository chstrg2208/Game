extends Node3D

var question: String = ""
var answer: int = 0
var options: Array[int] = []
var is_triggered: bool = false
var is_activated: bool = false

@onready var label_left: Label3D = $LabelLeft
@onready var label_center: Label3D = $LabelCenter
@onready var label_right: Label3D = $LabelRight

@onready var area_left: Area3D = $GateLeftArea
@onready var area_center: Area3D = $GateCenterArea
@onready var area_right: Area3D = $GateRightArea

func _ready() -> void:
	# Add activation trigger programmatically (placed 25m in front of the gate)
	var activation_area = Area3D.new()
	activation_area.collision_layer = 0
	activation_area.collision_mask = 2 # Detect player only
	add_child(activation_area)
	
	var col_shape = CollisionShape3D.new()
	var box_shape = BoxShape3D.new()
	box_shape.size = Vector3(12.0, 5.0, 1.0)
	col_shape.shape = box_shape
	activation_area.add_child(col_shape)
	activation_area.position = Vector3(0, 2.5, 25.0) # 25 units in front (Z is positive towards screen/backwards)
	
	activation_area.body_entered.connect(_on_activation_entered)
	
	# Connect gate triggers
	area_left.body_entered.connect(func(body): _on_gate_entered(body, 0))
	area_center.body_entered.connect(func(body): _on_gate_entered(body, 1))
	area_right.body_entered.connect(func(body): _on_gate_entered(body, 2))
	
	# Apply styling and neon colors
	setup_materials()

func setup(data: Dictionary) -> void:
	question = data.question
	answer = data.answer
	options = data.options
	
	# Update labels
	if label_left and label_center and label_right:
		label_left.text = str(options[0])
		label_center.text = str(options[1])
		label_right.text = str(options[2])

func setup_materials() -> void:
	# Dark wall material
	var wall_mat = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.06, 0.06, 0.1)
	wall_mat.metallic = 0.5
	wall_mat.roughness = 0.6
	
	var wall_main = $WallCombiner/WallMain
	if wall_main:
		wall_main.material = wall_mat
		
	# Style the labels with glowing neon outline colors
	# Left: Cyan
	label_left.outline_modulate = Color(0.0, 0.8, 1.0, 1.0)
	# Center: Magenta
	label_center.outline_modulate = Color(1.0, 0.0, 0.8, 1.0)
	# Right: Orange/Yellow
	label_right.outline_modulate = Color(1.0, 0.7, 0.0, 1.0)
	
	# Highlight outline thickness
	for label in [label_left, label_center, label_right]:
		label.outline_size = 28

func _on_activation_entered(body: Node3D) -> void:
	if is_activated or is_triggered:
		return
		
	if body.name == "Player" or body.is_in_group("Player") or body is CharacterBody3D:
		is_activated = true
		GameManager.set_active_question(question, answer)

func _on_gate_entered(body: Node3D, gate_idx: int) -> void:
	if is_triggered:
		return
		
	if body.name == "Player" or body.is_in_group("Player") or body is CharacterBody3D:
		is_triggered = true
		var chosen_value = options[gate_idx]
		
		var chosen_label: Label3D
		match gate_idx:
			0: chosen_label = label_left
			1: chosen_label = label_center
			2: chosen_label = label_right
			
		if chosen_value == answer:
			# CORRECT!
			GameManager.answer_correct()
			# Green flash on correct label
			animate_label_feedback(chosen_label, Color(0.0, 1.0, 0.2))
		else:
			# WRONG!
			GameManager.answer_wrong()
			# Red flash on wrong label
			animate_label_feedback(chosen_label, Color(1.0, 0.0, 0.0))
			if body.has_method("trigger_wrong_impact"):
				body.trigger_wrong_impact()

func animate_label_feedback(label: Label3D, color: Color) -> void:
	if label == null:
		return
	
	# Create a simple visual feedback tween
	label.outline_modulate = color
	var tween = create_tween()
	# Pulse size
	tween.tween_property(label, "font_size", 130, 0.15)
	tween.tween_property(label, "font_size", 96, 0.15)
	
	# Fade out other labels to highlight the choice
	for l in [label_left, label_center, label_right]:
		if l != label:
			var fade_tween = create_tween()
			fade_tween.tween_property(l, "modulate:a", 0.1, 0.2)
