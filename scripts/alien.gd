class_name Alien
extends CharacterBody2D
## An alien that boarded the player's ship from a docked AlienPod.
## Top-down movement, no gravity: it picks a random spot in the ship, walks
## there along a 4-direction path through the corridors (pathfinding comes
## from the EnemyPodLauncher's nav grid), waits a moment, then picks another.
## It never targets the chef; running into one costs the chef a life.
## It sits on physics layer 2, so the chef doesn't collide with its body.
## Every alien on board is in the "aliens" group.

@export var walkSpeed := 22.0       ## px/s (the chef moves 70 across, 35 up/down)
@export var minIdleTime := 0.5      ## seconds it waits after reaching a spot
@export var maxIdleTime := 2.0
@export var stuckTime := 0.75       ## seconds blocked before it gives up and picks a new spot

var nav: Node = null                ## the EnemyPodLauncher; set when it spawns this alien
var path := PackedVector2Array()
var pathIndex := 0
var idleTimeLeft := 0.0
var stuckTimer := 0.0
var walkTime := 0.0

@onready var sprite: Sprite2D = $Sprite2D
@onready var bodyShape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("aliens")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	idleTimeLeft = randf_range(minIdleTime, maxIdleTime)
	# Flash in so it's obvious something just got on board.
	modulate = Color(3.0, 3.0, 3.0)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.4)


func _physics_process(delta: float) -> void:
	if pathIndex >= path.size():
		velocity = Vector2.ZERO
		idleTimeLeft -= delta
		if idleTimeLeft <= 0.0:
			pickNewDestination()
	else:
		followPath(delta)
	animate(delta)


func followPath(delta: float) -> void:
	var step := walkSpeed * delta
	var toTarget := path[pathIndex] - global_position
	if toTarget.length() <= step:
		# Close enough: land on the waypoint so turns stay lined up with the gaps.
		velocity = toTarget / delta
		pathIndex += 1
		if pathIndex >= path.size():
			idleTimeLeft = randf_range(minIdleTime, maxIdleTime)
	else:
		velocity = toTarget.normalized() * walkSpeed

	var startPos := global_position
	move_and_slide()

	# Shouldn't happen on a clean path, but don't let it grind into a wall forever.
	if global_position.distance_to(startPos) < step * 0.25:
		stuckTimer += delta
		if stuckTimer >= stuckTime:
			pickNewDestination()
	else:
		stuckTimer = 0.0


func pickNewDestination() -> void:
	stuckTimer = 0.0
	path = PackedVector2Array()
	pathIndex = 0
	if nav == null or not nav.has_method("findPath"):
		idleTimeLeft = maxIdleTime
		return
	nav.ensureNav(getBodySize())
	path = nav.findPath(global_position, nav.randomNavPoint())
	if path.is_empty():
		idleTimeLeft = randf_range(minIdleTime, maxIdleTime)


func getBodySize() -> Vector2:
	var rect := bodyShape.shape.get_rect()
	return rect.size * bodyShape.global_scale.abs()


func animate(delta: float) -> void:
	if velocity.x < -0.1:
		sprite.flip_h = true
	elif velocity.x > 0.1:
		sprite.flip_h = false

	# Little hop while walking.
	if velocity.length() > 0.1:
		walkTime += delta
		sprite.position.y = -roundf(absf(sin(walkTime * 10.0)) * 2.0)
	else:
		walkTime = 0.0
		sprite.position.y = 0.0


func _on_attacking_hitbox_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		body.lose_life()
		queue_free()
