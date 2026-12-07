extends CharacterBody2D
## 2D platformer controller for Godot 4: run left/right, fall with gravity,
## and press interact (E) while touching a ladder to teleport to its top.
## Attach to a CharacterBody2D that has a CollisionShape2D child.

@export_group("Run")
@export var maxSpeedX := 70.0          ## px/s
@export var maxSpeedY := 35.0          ## px/s
@export var groundAcceleration := 1800.0
@export var groundFriction := 2200.0
@export var airAcceleration := 1100.0
@export var airFriction := 500.0

@export var lives := 3
var flash_tween: Tween
var invincible: bool = false;

@onready var Controls = get_node("../Controls")

@export_group("Input")
@export var leftAction: StringName = &"MoveLeft"
@export var rightAction: StringName = &"MoveRight"
@export var upAction: StringName = &"MoveUp"
@export var downAction: StringName = &"MoveDown"

#func _process(delta: float) -> void:
	#print(invincible)

func lose_life() -> void:
	if (!invincible):
		print("losing a life")
		visible = false
		lives -= 1
		Controls.lose_life()
		if (lives < 1):
			lose_game();
		else:
			print("thanosing enemies")
			var enemy_list = get_tree().get_nodes_in_group("aliens")
			enemy_list.shuffle()
			var half_count = enemy_list.size() / 2
		
			for i in range(half_count):
				enemy_list[i].queue_free()
			enemy_list = get_tree().get_nodes_in_group("aliens")
			for enemy in enemy_list:
				if enemy.global_position.y > 200:
					enemy.queue_free()
			respawn()
	visible = true

func respawn() -> void:
	invincible = true
	global_position = Vector2(124, 235)
	
	if flash_tween:
		flash_tween.kill()
	
	flash_tween = create_tween()
	flash_tween.set_loops(8)
	
	flash_tween.tween_callback($Chef.hide)
	flash_tween.tween_interval(0.05)
	flash_tween.tween_callback($Chef.show)
	flash_tween.tween_interval(0.05)
	print("no longer invincible")
	invincible = false
	

func lose_game() -> void:
	print("GAME HAS BEEN LOST")
	queue_free()
	
	
func win_game() -> void:
	print("GAME HAS BEEN WON")
	queue_free()


func _physics_process(delta: float) -> void:
	#if currentLadder != null and Input.is_action_just_pressed("Climb"):
	#	climb(currentLadder)

	var directionX := Input.get_axis(leftAction, rightAction)
	var directionY := Input.get_axis(upAction, downAction)
	flipSprite(directionX)
	#applyGravity(delta)
	applyHorizontal(directionX, delta)
	applyVertical(directionY, delta)

	move_and_slide()

func flipSprite(direction: float) -> void:
	if direction < 0:
		$Chef.flip_h = true
	elif direction > 0:
		$Chef.flip_h = false


func applyHorizontal(direction: float, delta: float) -> void:
	var targetSpeed := direction * maxSpeedX
	var rate: float

	if direction != 0.0:
		rate = groundAcceleration
		# Turning around feels sluggish without an extra kick.
		if signf(direction) != signf(velocity.x) and velocity.x != 0.0:
			rate += groundFriction
	else:
		rate = groundFriction

	velocity.x = move_toward(velocity.x, targetSpeed, rate * delta)
	
func applyVertical(direction: float, delta: float) -> void:
	var targetSpeed := direction * maxSpeedY
	var rate: float

	if direction != 0.0:
		rate = groundAcceleration
		# Turning around feels sluggish without an extra kick.
		if signf(direction) != signf(velocity.x) and velocity.x != 0.0:
			rate += groundFriction
	else:
		rate = groundFriction

	velocity.y = move_toward(velocity.y, targetSpeed, rate * delta)
