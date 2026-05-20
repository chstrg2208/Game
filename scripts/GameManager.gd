extends Node

enum Difficulty { EASY, MEDIUM, HARD }

var score: int = 0
var high_score: int = 0
var lives: int = 3
var difficulty: Difficulty = Difficulty.EASY

# Active question being displayed on HUD
var active_question: String = ""
var active_answer: int = 0

const SAVE_PATH = "user://highscore.cfg"

# Emitted when game state changes (score, lives, question)
signal game_state_changed
signal question_changed(new_question: String)

func _ready() -> void:
	load_high_score()
	setup_inputs()

func setup_inputs() -> void:
	# Programmatically register inputs so the project works out of the box
	var inputs = {
		"move_forward": [KEY_W, KEY_UP],
		"move_backward": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE]
	}
	
	for action in inputs.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			for key in inputs[action]:
				var event = InputEventKey.new()
				event.physical_keycode = key
				InputMap.action_add_event(action, event)

func reset_game() -> void:
	score = 0
	lives = 3
	active_question = "Prepare yourself!"
	active_answer = 0
	emit_signal("game_state_changed")

func set_active_question(question: String, answer: int) -> void:
	active_question = question
	active_answer = answer
	emit_signal("question_changed", question)
	emit_signal("game_state_changed")

func answer_correct() -> void:
	score += 1
	if score > high_score:
		high_score = score
		save_high_score()
	
	if SoundManager:
		SoundManager.play_correct()
		
	emit_signal("game_state_changed")

func answer_wrong() -> void:
	lives -= 1
	if SoundManager:
		SoundManager.play_wrong()
		
	emit_signal("game_state_changed")
	
	if lives <= 0:
		if score > high_score:
			high_score = score
			save_high_score()
		# Wait a small delay then go to game over scene
		get_tree().create_timer(1.0).timeout.connect(func():
			get_tree().change_scene_to_file("res://scenes/GameOver.tscn")
		)

func generate_math_problem() -> Dictionary:
	var q_text = ""
	var ans = 0
	var options: Array[int] = []
	var op = randi() % 2
	var a = 0
	var b = 0
	
	match difficulty:
		Difficulty.EASY:
			if op == 0:
				a = randi_range(1, 15)
				b = randi_range(1, 15)
				q_text = "%d + %d" % [a, b]
				ans = a + b
			else:
				a = randi_range(5, 20)
				b = randi_range(1, a)
				q_text = "%d - %d" % [a, b]
				ans = a - b
		Difficulty.MEDIUM:
			var mode = randi() % 3
			if mode == 0:
				a = randi_range(10, 50)
				b = randi_range(10, 50)
				q_text = "%d + %d" % [a, b]
				ans = a + b
			elif mode == 1:
				a = randi_range(20, 80)
				b = randi_range(5, a - 5)
				q_text = "%d - %d" % [a, b]
				ans = a - b
			else:
				a = randi_range(2, 9)
				b = randi_range(3, 10)
				q_text = "%d * %d" % [a, b]
				ans = a * b
		Difficulty.HARD:
			var mode = randi() % 3
			if mode == 0:
				# Division A / B = C
				var c = randi_range(3, 12)
				b = randi_range(3, 10)
				a = b * c
				q_text = "%d / %d" % [a, b]
				ans = c
			elif mode == 1:
				a = randi_range(6, 18)
				b = randi_range(5, 12)
				q_text = "%d * %d" % [a, b]
				ans = a * b
			else:
				# Parentheses: (A + B) * C or (A - B) * C
				a = randi_range(2, 8)
				b = randi_range(2, 8)
				var c = randi_range(2, 5)
				if randf() > 0.5:
					q_text = "(%d + %d) * %d" % [a, b, c]
					ans = (a + b) * c
				else:
					if a < b:
						var temp = a
						a = b
						b = temp
					q_text = "(%d - %d) * %d" % [a, b, c]
					ans = (a - b) * c

	# Generate decoy options
	options.append(ans)
	while options.size() < 3:
		var decoy = 0
		var offset = randi_range(-6, 6)
		# Ensure we don't pick 0 offset
		if offset == 0:
			offset = 1 if randf() > 0.5 else -1
			
		decoy = ans + offset
		
		# Make sure decoy is positive and unique
		if decoy > 0 and not options.has(decoy):
			options.append(decoy)
			
	options.shuffle()
	
	return {
		"question": q_text,
		"answer": ans,
		"options": options
	}

func save_high_score() -> void:
	var config = ConfigFile.new()
	config.set_value("save", "high_score", high_score)
	config.save(SAVE_PATH)

func load_high_score() -> void:
	var config = ConfigFile.new()
	var err = config.load(SAVE_PATH)
	if err == OK:
		high_score = config.get_value("save", "high_score", 0)
	else:
		high_score = 0
