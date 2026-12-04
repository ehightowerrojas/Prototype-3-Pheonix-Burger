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

#@export_group("Gravity")
#@export var gravity := 980.0           ## px/s²
#@export var maxFallSpeed := 650.0

@export_group("Input")
@export var leftAction: StringName = &"MoveLeft"
@export var rightAction: StringName = &"MoveRight"
@export var upAction: StringName = &"MoveUp"
@export var downAction: StringName = &"MoveDown"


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
