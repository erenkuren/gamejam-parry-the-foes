extends Area2D

@export var speed: float = 160.0
@export var reflect_speed: float = 280.0
@export var spin_speed: float = 12.0

var direction: Vector2 = Vector2.ZERO
var target_viking: Node2D = null
var is_reflected: bool = false
var start_y: float = 0.0
var target_y: float = 0.0

@export var min_scale: float = 1.0
@export var max_scale: float = 1.2

@onready var notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	notifier.screen_exited.connect(_on_screen_exited)

func setup(from_pos: Vector2, to_pos: Vector2, viking: Node2D) -> void:
	global_position = from_pos
	target_viking = viking
	direction = (to_pos - from_pos).normalized()
	start_y = from_pos.y
	target_y = to_pos.y
	# starting scale
	scale = Vector2(min_scale, min_scale)

func _physics_process(delta: float) -> void:
	rotation += spin_speed * delta

	if is_reflected:
		if is_instance_valid(target_viking):
			direction = (target_viking.global_position - global_position).normalized()
			global_position += direction * reflect_speed * delta
			# scaleing down
			var t := clampf(inverse_lerp(target_y, start_y, global_position.y), 0.0, 1.0)
			var s := lerpf(max_scale, min_scale, t)
			scale = Vector2(s, s)

			if global_position.distance_to(target_viking.global_position) < 14.0:
				target_viking.die()
				queue_free()
		else:
			queue_free()
	else:
		# axe check if its in parrybox
		for area in get_overlapping_areas():
			if area.name == "ParryBox":
				var p := area.get_parent()
				if p and p.get("is_parrying") and not p.get("is_dead"):
					reflect()
					return

		global_position += direction * speed * delta
		global_position += direction * speed * delta
		# scaleing up
		var t := clampf(inverse_lerp(start_y, target_y, global_position.y), 0.0, 1.0)
		var s := lerpf(min_scale, max_scale, t)
		scale = Vector2(s, s)

func reflect() -> void:
	if is_reflected:
		return
	is_reflected = true
	spin_speed *= -1.8 #speed up parryed axe
	modulate = Color(1.8, 1.5, 0.5) # reflected color change

	if get_tree().current_scene.has_method("on_parry_success"):
		get_tree().current_scene.on_parry_success(global_position)

func _on_area_entered(area: Area2D) -> void:
	if is_reflected:
		return
	
	if area.name == "ParryBox":
		var p := area.get_parent()
		if p and p.get("is_parrying") and not p.get("is_dead"):
			reflect()

func _on_body_entered(body: Node2D) -> void:
	if is_reflected:
		return
	if body.is_in_group("player"):
		if body.is_dead:
			return
		if body.is_parrying:
			reflect()
		else:
			body.die()

func _on_screen_exited() -> void:
	if not is_reflected:
		queue_free()
