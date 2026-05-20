extends Control

@onready var score_val: Label = $CenterBox/Panel/Margin/VBox/ScoreVal
@onready var high_score_val: Label = $CenterBox/Panel/Margin/VBox/HighScoreVal

@onready var btn_retry: Button = $CenterBox/ButtonsVBox/BtnRetry
@onready var btn_menu: Button = $CenterBox/ButtonsVBox/BtnMenu
@onready var btn_exit: Button = $CenterBox/ButtonsVBox/BtnExit

func _ready() -> void:
	# Ensure mouse is visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	
	# Play sad game over tune
	if SoundManager:
		SoundManager.play_game_over()
		
	# Display stats
	score_val.text = "FINAL SCORE: %d" % GameManager.score
	high_score_val.text = "HIGH SCORE: %d" % GameManager.high_score
	
	# Connect buttons
	btn_retry.pressed.connect(_on_retry_pressed)
	btn_menu.pressed.connect(_on_menu_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)

func _on_retry_pressed() -> void:
	if SoundManager:
		SoundManager.play_click()
	# Restart the game loop
	get_tree().change_scene_to_file("res://scenes/Game.tscn")

func _on_menu_pressed() -> void:
	if SoundManager:
		SoundManager.play_click()
	# Go back to main menu
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")

func _on_exit_pressed() -> void:
	if SoundManager:
		SoundManager.play_click()
	# Close the application
	get_tree().quit()
