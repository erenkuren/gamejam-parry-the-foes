extends CharacterBody2D

enum State { IDLE, ATTACK, DEAD }
var current_state: State = State.IDLE

# the frames that attack started
@export var active_start_frame: int = 7
@export var active_end_frame: int = 10

# the lenght of attack
@export var extended_width: float = 64.0
@export var extended_offset_x: float = -36.0

var gravity: float = ProjectSettings.get_setting("physics/2d/default_gravity")

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var detection_zone: Area2D = $DetectionZone
@onready var attack_box: Area2D = $AttackBox
@onready var attack_shape: CollisionShape2D = $AttackBox/CollisionShape2D
@onready var alert_label: Label = $AlertLabel

func _ready() -> void:
	# copying the enemy so it can have indivisual hitboxes and collision
	attack_shape.shape = attack_shape.shape.duplicate()
	attack_box.monitoring = false
	alert_label.visible = false
	anim.play("idle")

	detection_zone.body_entered.connect(_on_detection_zone_body_entered)
	anim.frame_changed.connect(_on_anim_frame_changed)
	anim.animation_finished.connect(_on_anim_animation_finished)
	attack_box.area_entered.connect(_on_attack_box_area_entered)
	attack_box.body_entered.connect(_on_attack_box_body_entered)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta
	move_and_slide()

func _on_detection_zone_body_entered(body: Node2D) -> void:
	if current_state == State.IDLE and body.is_in_group("player"):
		start_attack()

func start_attack() -> void:
	current_state = State.ATTACK
	alert_label.visible = true
	anim.play("attack")

func _on_anim_frame_changed() -> void:
	if current_state != State.ATTACK or anim.animation != "attack":
		return

	if anim.frame >= active_start_frame and anim.frame <= active_end_frame:
		attack_box.monitoring = true
		alert_label.visible = false
		var rect := attack_shape.shape as RectangleShape2D
		if rect:
			rect.size.x = extended_width
			attack_shape.position.x = extended_offset_x
	else:
		attack_box.monitoring = false

func _on_anim_animation_finished() -> void:
	if current_state == State.ATTACK and anim.animation == "attack":
		attack_box.monitoring = false
		current_state = State.IDLE
		anim.play("idle")

func _on_attack_box_area_entered(area: Area2D) -> void:
	if current_state != State.ATTACK:
		return
	if area.name == "ParryBox":
		var p := area.get_parent()
		if p and p.get("is_parrying") and not p.get("is_dead"):
			on_parried()
		
func _on_attack_box_body_entered(body: Node2D) -> void:
	if current_state != State.ATTACK:
		return
	if body.is_in_group("player"):
		if body.is_parrying:
			on_parried()
		else:
			body.die()

func on_parried() -> void:
	if get_tree().current_scene.has_method("on_parry_success"):
		get_tree().current_scene.on_parry_success(global_position)
	if get_tree().current_scene.has_method("spawn_death_effect"):
		get_tree().current_scene.spawn_death_effect(global_position)
	current_state = State.DEAD
	#freeing collision
	set_physics_process(false)
	$CollisionShape2D.set_deferred("disabled", true)
	alert_label.visible = false
	attack_box.set_deferred("monitoring", false)
	detection_zone.set_deferred("monitoring", false)
	
	

	anim.play("death")
	await anim.animation_finished
	queue_free()
