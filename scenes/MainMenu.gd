extends Control

@onready var btn_easy: Button = $ContentHBox/MenuPanel/Margin/VBox/DifficultyHBox/BtnEasy
@onready var btn_medium: Button = $ContentHBox/MenuPanel/Margin/VBox/DifficultyHBox/BtnMedium
@onready var btn_hard: Button = $ContentHBox/MenuPanel/Margin/VBox/DifficultyHBox/BtnHard

@onready var btn_start: Button = $ContentHBox/MenuPanel/Margin/VBox/BtnStart
@onready var btn_exit: Button = $ContentHBox/MenuPanel/Margin/VBox/BtnExit

func _ready() -> void:
	# Ensure mouse cursor is visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Connect difficulty toggles
	btn_easy.toggled.connect(func(pressed): _on_difficulty_toggled(pressed, GameManager.Difficulty.EASY))
	btn_medium.toggled.connect(func(pressed): _on_difficulty_toggled(pressed, GameManager.Difficulty.MEDIUM))
	btn_hard.toggled.connect(func(pressed): _on_difficulty_toggled(pressed, GameManager.Difficulty.HARD))
	
	# Connect action buttons
	btn_start.pressed.connect(_on_start_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)
	
	# Initial UI updates based on GameManager state
	_update_difficulty_buttons(GameManager.difficulty)

func _on_difficulty_toggled(pressed: bool, diff: GameManager.Difficulty) -> void:
	if not pressed:
		return
		
	# Play click sound
	if SoundManager:
		SoundManager.play_click()
		
	GameManager.difficulty = diff
	_update_difficulty_buttons(diff)

func _update_difficulty_buttons(active_diff: GameManager.Difficulty) -> void:
	# Ensure button state matches actual setting and handle radio-toggle logic
	btn_easy.button_pressed = (active_diff == GameManager.Difficulty.EASY)
	btn_medium.button_pressed = (active_diff == GameManager.Difficulty.MEDIUM)
	btn_hard.button_pressed = (active_diff == GameManager.Difficulty.HARD)
	
	# Visual highlight through custom color overrides (or default themes)
	_set_button_color(btn_easy, active_diff == GameManager.Difficulty.EASY)
	_set_button_color(btn_medium, active_diff == GameManager.Difficulty.MEDIUM)
	_set_button_color(btn_hard, active_diff == GameManager.Difficulty.HARD)

func _set_button_color(btn: Button, active: bool) -> void:
	if active:
		btn.add_theme_color_override("font_color", Color(0.0, 0.9, 1.0))
	else:
		btn.remove_theme_color_override("font_color")

func _on_start_pressed() -> void:
	if SoundManager:
		SoundManager.play_click()
	# Load main game scene
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_exit_pressed() -> void:
	if SoundManager:
		SoundManager.play_click()
	# Close the application
	get_tree().quit()
