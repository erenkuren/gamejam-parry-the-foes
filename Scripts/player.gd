extends CharacterBody2D

@export var move_speed: float = 130.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var is_parrying: bool = false
var parry_landed: bool = false
var is_dead: bool = false


@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var parry_box: Area2D = $ParryBox
@onready var parry_timer: Timer = $ParryTimer
@onready var cooldown_timer: Timer = $CooldownTimer

func _ready() -> void:
	parry_box.monitoring = false
	parry_box.monitorable = false
	parry_timer.timeout.connect(_on_parry_timer_timeout)
	add_to_group("player")

func _physics_process(delta: float) -> void:
	 
	if is_dead:
		return
		
	# gravity
	if not is_on_floor():
		velocity.y += gravity * delta

	# parry and run
	if Input.is_action_just_pressed("action") and not is_parrying and cooldown_timer.is_stopped():
		start_parry()

	if is_parrying:
		velocity.x = 0.0
	elif Input.is_action_pressed("action"):
		velocity.x = move_speed
		if anim.sprite_frames.has_animation("run"):
			anim.play("run")
	else:
		velocity.x = 0.0
		if anim.sprite_frames.has_animation("idle"):
			anim.play("idle")

	move_and_slide()

func start_parry() -> void:
	if is_dead:
		return
	parry_landed = false
	is_parrying = true
	parry_box.monitoring = true
	parry_box.monitorable = true
	parry_timer.start()
	if anim.sprite_frames.has_animation("parry"):
		anim.play("parry")

func _on_parry_timer_timeout() -> void:
	is_parrying = false
	parry_box.monitoring = false
	parry_box.monitorable = false
	cooldown_timer.start()

	if not parry_landed and get_tree().current_scene.has_method("play_miss_sound"):
		get_tree().current_scene.play_miss_sound()
	
func die() -> void:
	if is_dead or is_parrying:
		return
	is_dead = true
	parry_box.set_deferred("monitoring", false)
	parry_box.set_deferred("monitorable", false)
	parry_timer.stop()
	if get_tree().current_scene.has_method("game_over"):
		get_tree().current_scene.game_over()
