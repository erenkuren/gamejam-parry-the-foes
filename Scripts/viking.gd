extends Node2D
#for feedforward
@export var lead_factor: float = 0.15

@export var axe_scene: PackedScene
@export var throw_range_x: float = 260.0

var is_dead: bool = false
var player: Node2D = null

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var throw_timer: Timer = $ThrowTimer

func _ready() -> void:
	player = get_tree().get_first_node_in_group("player")
	throw_timer.timeout.connect(_on_throw_timer_timeout)
	if anim.sprite_frames and anim.sprite_frames.has_animation("idle"):
		anim.play("idle")

func _on_throw_timer_timeout() -> void:
	if is_dead or not is_instance_valid(player):
		return

	# range detection for axe throw
	var dist_x := absf(player.global_position.x - global_position.x)
	if dist_x <= throw_range_x:
		throw_axe()

func throw_axe() -> void:
	if anim.sprite_frames and anim.sprite_frames.has_animation("attack"):
		anim.play("attack")

	var axe := axe_scene.instantiate()
	get_tree().current_scene.add_child(axe)

	# Feedforward
	var dist := global_position.distance_to(player.global_position)
	var travel_time: float = dist / float(axe.speed)
	var predicted_pos: Vector2 = player.global_position + Vector2(player.velocity.x * travel_time * lead_factor, -16.0)

	axe.setup(global_position, predicted_pos, self)

func die() -> void:
	if is_dead:
		return
	is_dead = true
	throw_timer.stop()
	
	#death particale
	if get_tree().current_scene.has_method("spawn_death_effect"):
		get_tree().current_scene.spawn_death_effect(global_position)

	if anim.sprite_frames and anim.sprite_frames.has_animation("death"):
		anim.play("death")
		await anim.animation_finished
	queue_free()
