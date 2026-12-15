extends Control

const MAIN_SCENE_PATH := "res://Scene/main.tscn"

@export var bg_scroll_speed: float = 18.0

@onready var parallax_bg: Node2D = $ParallaxBG
@onready var high_score_label: Label = $CenterContainer/VBoxContainer/HighScoreLabel
@onready var play_button: Button = $CenterContainer/VBoxContainer/PlayButton
@onready var quit_button: Button = $CenterContainer/VBoxContainer/QuitButton

var bg_time: float = 0.0

func _ready() -> void:
	parallax_bg.scale = Vector2(2, 2)
	parallax_bg.position.y = -80.0
	high_score_label.text = "HIGHEST SCORE: %d" % SaveManager.high_score

	play_button.pressed.connect(_start_game)
	quit_button.pressed.connect(_quit_game)
	play_button.grab_focus()

	if OS.get_name() == "Web":
		quit_button.visible = false

func _process(delta: float) -> void:
	# Parallax sliding
	for layer in parallax_bg.get_children():
		if "scroll_offset" in layer:
			layer.scroll_offset.x -= bg_scroll_speed * layer.scroll_scale.x * delta

	if Input.is_action_just_pressed("action"):
		_start_game()

	if Input.is_action_just_pressed("action"):
		_start_game()

var is_starting: bool = false

func _start_game() -> void:
	if is_starting or not is_inside_tree():
		return
	is_starting = true
	set_process(false)
	get_tree().change_scene_to_file(MAIN_SCENE_PATH)

func _quit_game() -> void:
	get_tree().quit()
