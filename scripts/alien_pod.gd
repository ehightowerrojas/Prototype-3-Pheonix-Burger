class_name AlienPod
extends Sprite2D
## A boarding pod fired by the enemy ship. It drops straight down its lane
## toward the player's ship. If a player bolt touches it, it blows up;
## if it reaches landingY first, it docks and its aliens board the ship.
## Spawned and wired up by EnemyPodLauncher.

signal destroyed(pod: AlienPod)
signal docked(pod: AlienPod)

@export var fallSpeed := 14.0                  ## px/s
@export var landingY := 182.0                  ## global y where the pod latches onto the player's ship
@export var hitHalfSize := Vector2(10.0, 13.0) ## how close (px) a bolt's centre must get to count as a hit
@export var wobbleAmount := 1.0                ## px of side-to-side drift while falling
@export var wobbleSpeed := 3.0

var lane := 0          ## set by the launcher: which cannon lane (0 = leftmost) this pod is in
var laneX := 0.0
var age := 0.0
var finished := false  ## true once the pod has been shot or has docked


func _ready() -> void:
	laneX = position.x
	add_to_group("alienPods")


func _process(delta: float) -> void:
	if finished:
		return

	age += delta
	position.y += fallSpeed * delta
	position.x = laneX + sin(age * wobbleSpeed) * wobbleAmount

	if checkBoltHit():
		return
	if global_position.y >= landingY:
		dock()


## Small bolts add themselves to the "playerBolts" group (see small_bolt.gd).
func checkBoltHit() -> bool:
	for bolt in get_tree().get_nodes_in_group("playerBolts"):
		if bolt.is_queued_for_deletion():
			continue
		var offset: Vector2 = bolt.global_position - global_position
		if absf(offset.x) <= hitHalfSize.x and absf(offset.y) <= hitHalfSize.y:
			bolt.queue_free()
			explode()
			return true
	return false


func explode() -> void:
	finished = true
	destroyed.emit(self)
	spawnDebris()

	var tween := create_tween().set_parallel()
	tween.tween_property(self, "scale", scale * 1.8, 0.2)
	tween.tween_property(self, "modulate", Color(1.0, 0.6, 0.2, 0.0), 0.2)
	tween.chain().tween_callback(queue_free)


func dock() -> void:
	finished = true
	global_position.y = landingY

	var restScale := scale
	var tween := create_tween()
	# Quick squash as it slams into the hull, then the aliens climb out.
	tween.tween_property(self, "scale", Vector2(restScale.x * 1.25, restScale.y * 0.7), 0.08)
	tween.tween_property(self, "scale", restScale, 0.08)
	tween.tween_callback(docked.emit.bind(self))
	tween.tween_interval(0.4)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)


## One-shot burst of square pixels, added next to the pod so it outlives it.
func spawnDebris() -> void:
	var burst := CPUParticles2D.new()
	burst.one_shot = true
	burst.emitting = false
	burst.amount = 14
	burst.lifetime = 0.5
	burst.explosiveness = 1.0
	burst.spread = 180.0
	burst.gravity = Vector2.ZERO
	burst.initial_velocity_min = 20.0
	burst.initial_velocity_max = 55.0
	burst.scale_amount_min = 2.0
	burst.scale_amount_max = 2.0
	burst.color = Color(1.0, 0.75, 0.3)
	burst.z_index = z_index
	get_parent().add_child(burst)
	burst.global_position = global_position
	burst.finished.connect(burst.queue_free)
	burst.emitting = true
