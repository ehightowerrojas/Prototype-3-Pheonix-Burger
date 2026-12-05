class_name Alien
extends CharacterBody2D
## An alien that boarded the player's ship from a docked AlienPod.
## Wanders back and forth along whatever floor it lands on, turning at walls
## and stopping now and then. It sits on physics layer 2, so it stands on the
## floors (layer 1) but doesn't block the chef.
## Every alien on board is in the "aliens" group.

@export var walkSpeed := 25.0       ## px/s
@export var gravity := 980.0        ## px/s²
@export var maxFallSpeed := 650.0
@export var minWanderTime := 1.0    ## seconds before it may change its mind
@export var maxWanderTime := 3.0
@export_range(0.0, 1.0) var idleChance := 0.3  ## chance each change of mind is to stand still

var direction := 0.0
var wanderTimeLeft := 0.0
var walkTime := 0.0

@onready var sprite: Sprite2D = $Sprite2D

func _ready() -> void:
	add_to_group("aliens")
	direction = [-1.0, 1.0].pick_random()
	wanderTimeLeft = randf_range(minWanderTime, maxWanderTime)
	# Flash in so it's obvious something just got on board.
	modulate = Color(3.0, 3.0, 3.0)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)


func _physics_process(delta: float) -> void:
	velocity.y = minf(velocity.y + gravity * delta, maxFallSpeed)

	wanderTimeLeft -= delta
	if wanderTimeLeft <= 0.0:
		pickNewDirection()

	velocity.x = direction * walkSpeed
	move_and_slide()

	if is_on_wall() and direction != 0.0:
		direction = signf(get_wall_normal().x)

	animate(delta)


func pickNewDirection() -> void:
	wanderTimeLeft = randf_range(minWanderTime, maxWanderTime)
	if randf() < idleChance:
		direction = 0.0
	else:
		direction = [-1.0, 1.0].pick_random()


func animate(delta: float) -> void:
	if direction < 0.0:
		sprite.flip_h = true
	elif direction > 0.0:
		sprite.flip_h = false

	# Little hop while walking.
	if direction != 0.0 and is_on_floor():
		walkTime += delta
		sprite.position.y = -roundf(absf(sin(walkTime * 10.0)) * 2.0)
	else:
		walkTime = 0.0
		sprite.position.y = 0.0


func _on_attacking_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.lose_life()
		queue_free() 
