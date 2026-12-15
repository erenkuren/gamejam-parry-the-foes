extends Node2D
#UI
@onready var score_label: Label = $UI/ScoreLabel
@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var game_over_card: PanelContainer = $UI/GameOverPanel/CenterContainer/Card
@onready var final_score_label: Label = $UI/GameOverPanel/CenterContainer/Card/MarginContainer/VBoxContainer/FinalScoreLabel
@onready var high_score_label: Label = $UI/GameOverPanel/CenterContainer/Card/MarginContainer/VBoxContainer/HighScoreLabel
@onready var new_record_label: Label = $UI/GameOverPanel/CenterContainer/Card/MarginContainer/VBoxContainer/NewRecordLabel
@onready var restart_button: Button = $UI/GameOverPanel/CenterContainer/Card/MarginContainer/VBoxContainer/ButtonRow/RestartButton
@onready var menu_button: Button = $UI/GameOverPanel/CenterContainer/Card/MarginContainer/VBoxContainer/ButtonRow/MenuButton

@onready var parry_particles: CPUParticles2D = $ParryParticles
@onready var death_particles: CPUParticles2D = $DeathParticles

@onready var parry_sound: AudioStreamPlayer = $ParrySound
@onready var miss_sword_sound: AudioStreamPlayer = $MissSwordSound
@onready var death_sound: AudioStreamPlayer = $DeathSound
@onready var game_over_sound: AudioStreamPlayer = $GameOverSound
@onready var music_player: AudioStreamPlayer = $MusicPlayer

@export_group("Camera and graound")
@export var camera_scroll_speed: float = 60.0
@export var ground_tile_y: int = 7 
@export var ground_source_id: int = 0
@export var ground_top_atlas: Vector2i = Vector2i(1, 0) 
@export var ground_fill_atlas: Vector2i = Vector2i(1, 1)

@export_group("Enemys")
@export var viking_foot_offset: float = 25.0
@export var melee_enemy_scene: PackedScene
@export var viking_enemy_scene: PackedScene
@export var min_enemy_gap: float = 160.0
@export var max_enemy_gap: float = 250.0

@export_group("Random enviorment (AtlasTexture)")
@export var decor_textures: Array[Texture2D] = [] 
@export var platform_textures: Array[Texture2D] = []
@export var min_decor_gap: float = 35.0
@export var max_decor_gap: float = 85.0

@onready var player: CharacterBody2D = $Player
@onready var camera: Camera2D = $MainCamera
@onready var ground_layer: TileMapLayer = $GroundLayer
@onready var decor_container: Node2D = $DecorContainer
@onready var enemy_container: Node2D = $EnemyContainer

#start speed of game
var current_scroll_speed: float = 60.0

var prev_camera_x: float = 0.0

const HALF_VIEWPORT_WIDTH: float = 240.0
const TILE_SIZE: int = 32

var next_ground_tile_x: int = 0
var last_cleaned_tile_x: int = -20
var next_decor_x: float = 120.0
var next_enemy_x: float = 380.0

#UI
var score: int = 0
var bonus_score: int = 0
var start_x: float = 0.0
var max_distance_x: float = 0.0
var shake_amount: float = 0.0
var is_game_over: bool = false
var can_restart: bool = false

func _ready() -> void:
	# UI
	restart_button.pressed.connect(_on_restart_button_pressed)
	menu_button.pressed.connect(_on_menu_button_pressed)

	var ground_top_y := float(ground_tile_y * TILE_SIZE)

	#camera set
	camera.position.y = (ground_tile_y + 3) * TILE_SIZE - 135.0

	#parralax set
	var bg_tex: Texture2D = $BGCanvas/ParallaxBG/Layer5/Sprite2D.texture
	var bg_height: float = bg_tex.get_height() * $BGCanvas/ParallaxBG/Layer5/Sprite2D.scale.y
	$BGCanvas/ParallaxBG.position.y = ground_top_y - bg_height + 145


	current_scroll_speed = camera_scroll_speed
	prev_camera_x = camera.position.x
	start_x = player.global_position.x
	max_distance_x = start_x
	game_over_panel.visible = false
	next_ground_tile_x = -15
	update_ground()

func _process(delta: float) -> void:
	# shake smooth
	if shake_amount > 0.0:
		camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_amount
		shake_amount = lerpf(shake_amount, 0.0, 14.0 * delta)
	else:
		camera.offset = Vector2.ZERO

	if is_game_over:
		if can_restart and Input.is_action_just_pressed("action"):
			get_tree().reload_current_scene()
		return

	#camera and its speed
	current_scroll_speed = camera_scroll_speed + minf(score * 0.06, 60.0)
	camera.position.x += current_scroll_speed * delta
	if player.global_position.x > camera.position.x:
		camera.position.x = player.global_position.x
		 
	var cam_dx := camera.position.x - prev_camera_x
	prev_camera_x = camera.position.x
	for layer in $BGCanvas/ParallaxBG.get_children():
		if "scroll_offset" in layer and "scroll_scale" in layer:
			layer.scroll_offset.x -= cam_dx * layer.scroll_scale.x
			if layer.repeat_size.x > 0.0:
				layer.scroll_offset.x = fposmod(layer.scroll_offset.x, layer.repeat_size.x) - layer.repeat_size.x
				
	#score due to disdtance
	if player.global_position.x > max_distance_x:
		max_distance_x = player.global_position.x
		update_score_ui()

	if player.global_position.x < camera.position.x - (HALF_VIEWPORT_WIDTH + 16.0):
		game_over()
		return

	update_ground()
	spawn_decor_ahead()
	spawn_enemies_ahead()
	cleanup_behind()

func update_ground() -> void:
	var right_edge_tile := int((camera.position.x + HALF_VIEWPORT_WIDTH + 128.0) / TILE_SIZE)
	while next_ground_tile_x <= right_edge_tile:
		ground_layer.set_cell(Vector2i(next_ground_tile_x, ground_tile_y), ground_source_id, ground_top_atlas)
		ground_layer.set_cell(Vector2i(next_ground_tile_x, ground_tile_y + 1), ground_source_id, ground_fill_atlas)
		ground_layer.set_cell(Vector2i(next_ground_tile_x, ground_tile_y + 2), ground_source_id, ground_fill_atlas)
		ground_layer.set_cell(Vector2i(next_ground_tile_x, ground_tile_y + 3), ground_source_id, ground_fill_atlas)
		next_ground_tile_x += 1

	var left_edge_tile := int((camera.position.x - HALF_VIEWPORT_WIDTH - 160.0) / TILE_SIZE)
	while last_cleaned_tile_x < left_edge_tile:
		ground_layer.erase_cell(Vector2i(last_cleaned_tile_x, ground_tile_y))
		ground_layer.erase_cell(Vector2i(last_cleaned_tile_x, ground_tile_y + 1))
		ground_layer.erase_cell(Vector2i(last_cleaned_tile_x, ground_tile_y + 2))
		ground_layer.erase_cell(Vector2i(last_cleaned_tile_x, ground_tile_y + 3))
		last_cleaned_tile_x += 1

func spawn_decor_ahead() -> void:
	if decor_textures.is_empty():
		return
	var spawn_limit_x := camera.position.x + HALF_VIEWPORT_WIDTH + 100.0
	var ground_top_y := float(ground_tile_y * TILE_SIZE)

	while next_decor_x < spawn_limit_x:
		var tex: Texture2D = decor_textures.pick_random()
		var sprite := Sprite2D.new()
		sprite.texture = tex
		sprite.centered = false
		sprite.offset = Vector2(-tex.get_width() * 0.5, -tex.get_height())
		sprite.position = Vector2(next_decor_x, ground_top_y)
		sprite.z_index = -1
		decor_container.add_child(sprite)

		next_decor_x += randf_range(min_decor_gap, max_decor_gap)

func spawn_enemies_ahead() -> void:
	var spawn_limit_x := camera.position.x + HALF_VIEWPORT_WIDTH + 120.0
	var ground_top_y := float(ground_tile_y * TILE_SIZE)

	while next_enemy_x < spawn_limit_x:
		if randf() < 0.5 and melee_enemy_scene:
			var melee := melee_enemy_scene.instantiate()
			melee.position = Vector2(next_enemy_x, ground_top_y - 16.0)
			enemy_container.add_child(melee)
		elif viking_enemy_scene:
			var platform_top_y := ground_top_y - 40.0
			if not platform_textures.is_empty():
				var plat_tex: Texture2D = platform_textures.pick_random()
				var plat_sprite := Sprite2D.new()
				plat_sprite.texture = plat_tex
				plat_sprite.centered = false
				plat_sprite.offset = Vector2(-plat_tex.get_width() * 0.5, -plat_tex.get_height())
				plat_sprite.position = Vector2(next_enemy_x, ground_top_y)
				decor_container.add_child(plat_sprite)
				platform_top_y = ground_top_y - plat_tex.get_height()

			var viking := viking_enemy_scene.instantiate()
			viking.position = Vector2(next_enemy_x, platform_top_y - viking_foot_offset)
			enemy_container.add_child(viking)
		#incresing spawn rate 
		var difficulty_shrink := minf(score * 0.05, 45.0)
		next_enemy_x += randf_range(min_enemy_gap - difficulty_shrink, max_enemy_gap - difficulty_shrink)

func cleanup_behind() -> void:
	var delete_x := camera.position.x - HALF_VIEWPORT_WIDTH - 150.0
	for child in decor_container.get_children():
		if child.position.x < delete_x:
			child.queue_free()
	for child in enemy_container.get_children():
		if child.position.x < delete_x:
			child.queue_free()

func update_score_ui() -> void:
	var dist_score := int((max_distance_x - start_x) / 16.0)
	score = dist_score + bonus_score
	score_label.text = "Score: %d" % score

func play_miss_sound() -> void:
	if miss_sword_sound.stream:
		miss_sword_sound.pitch_scale = randf_range(0.95, 1.08)
		miss_sword_sound.play(0.17)

func on_parry_success(hit_pos: Vector2) -> void:
	if is_game_over:
		return
	
	player.cooldown_timer.stop()
	player.parry_landed = true
	bonus_score += 25
	update_score_ui()

	if parry_sound.stream:
		parry_sound.pitch_scale = randf_range(0.92, 1.12)
		parry_sound.play(0.20)

	parry_particles.global_position = hit_pos
	parry_particles.restart()
	parry_particles.emitting = true
	shake_amount = 4.5

	Engine.time_scale = 0.05
	await get_tree().create_timer(0.12, true, false, true).timeout
	Engine.time_scale = 1.0

func spawn_death_effect(pos: Vector2) -> void:
	if death_sound.stream:
		death_sound.pitch_scale = randf_range(0.95, 1.08)
		death_sound.play(0.04)

	death_particles.global_position = pos
	death_particles.restart()
	death_particles.emitting = true

func game_over() -> void:
	if is_game_over:
		return

	if music_player.playing:
		music_player.stop()
	if game_over_sound.stream:
		game_over_sound.play()

	is_game_over = true
	Engine.time_scale = 1.0
	player.set_physics_process(false)
	player.visible = false
	player.is_dead = true

	var is_new_record := SaveManager.update_high_score(score)
	score_label.visible = false
	final_score_label.text = "SCORE: %d" % score
	high_score_label.text = "HIGHEST SCORE: %d" % SaveManager.high_score
	new_record_label.visible = is_new_record

	game_over_panel.modulate.a = 0.0
	game_over_panel.visible = true
	await get_tree().process_frame # wait

	game_over_card.pivot_offset = game_over_card.size * 0.5
	game_over_card.scale = Vector2(0.5, 0.5)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(game_over_panel, "modulate:a", 1.0, 0.25)
	tween.tween_property(game_over_card, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	
	await get_tree().create_timer(0.4).timeout
	can_restart = true

func _on_restart_button_pressed() -> void:
	get_tree().reload_current_scene()

func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://Scene/main_menu.tscn")
