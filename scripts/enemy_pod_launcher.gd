extends Node2D
## Makes the enemy ship shoot alien pods down at the player's ship.
## Each enemy cannon is a lane that lines up with one of the player's small
## cannons, so the player has to fire the matching cannon to stop the pod.
## A pod that gets through docks, and aliens appear inside the ship under
## the main cannon for that lane.
## Put this node in the main scene; the default paths match node_2d.tscn.

signal podLaunched(pod: AlienPod)
signal podShotDown(lane: int)
signal alienBoarded(alien: Alien)

const alienPodScene := preload("res://AlienPod.tscn")
const alienScene := preload("res://Alien.tscn")

@export var enabled := true

@export_group("Lanes")
## Enemy cannons the pods come out of, left to right. One lane per cannon.
@export var enemyCannonPaths: Array[NodePath] = [
	^"../SmallCannons/EnemyCannon",
	^"../SmallCannons/EnemyCannon2",
	^"../SmallCannons/EnemyCannon3",
	^"../SmallCannons/EnemyCannon4",
]
## Where aliens board inside the ship for each lane (only x is used).
## Defaults to the main cannon that fires up that lane.
@export var boardingPointPaths: Array[NodePath] = [
	^"../Main Cannons/CannonHead",
	^"../Main Cannons/CannonHead2",
	^"../Main Cannons/CannonHead3",
	^"../Main Cannons/CannonHead4",
]
@export var boardingY := 100.0     ## global y aliens appear at inside the ship (just above the top floor)
@export var podSpawnOffset := 12.0 ## px below an enemy cannon's centre that its pod appears

@export_group("Timing")
@export var firstLaunchDelay := 4.0  ## seconds before the first pod
@export var minLaunchDelay := 6.0    ## seconds between pods
@export var maxLaunchDelay := 10.0
@export var maxPodsInFlight := 2     ## never more than one per lane either

@export_group("Pods")
@export var podFallSpeed := 14.0     ## px/s; the drop takes about 9 s at the default
@export var podLandingY := 182.0     ## global y where a pod docks with the player's ship
@export var aliensPerPod := 1

var enemyCannons: Array[Node2D] = []
var boardingPoints: Array[Node2D] = []
var podsInFlight := {}       ## lane -> AlienPod
var cannonRestY := {}        ## enemy cannon -> its resting y, for the recoil kick
var launchTimer: Timer


func _ready() -> void:
	for path in enemyCannonPaths:
		enemyCannons.append(get_node(path) as Node2D)
	for path in boardingPointPaths:
		boardingPoints.append(get_node(path) as Node2D)
	if enemyCannons.size() != boardingPoints.size():
		push_warning("EnemyPodLauncher: need one boarding point per enemy cannon.")

	launchTimer = Timer.new()
	launchTimer.one_shot = true
	add_child(launchTimer)
	launchTimer.timeout.connect(onLaunchTimer)
	launchTimer.start(firstLaunchDelay)


func onLaunchTimer() -> void:
	if enabled:
		launchPod()
	launchTimer.start(randf_range(minLaunchDelay, maxLaunchDelay))


## Fires a pod down a lane (random free lane if lane is -1).
## Returns null if there's no room for another pod right now.
func launchPod(lane := -1) -> AlienPod:
	var freeLanes: Array[int] = []
	for i in mini(enemyCannons.size(), boardingPoints.size()):
		if not podsInFlight.has(i):
			freeLanes.append(i)
	if freeLanes.is_empty() or podsInFlight.size() >= maxPodsInFlight:
		return null
	if lane < 0:
		lane = freeLanes.pick_random()
	elif not freeLanes.has(lane):
		return null

	var cannon := enemyCannons[lane]
	var pod: AlienPod = alienPodScene.instantiate()
	pod.lane = lane
	pod.fallSpeed = podFallSpeed
	pod.landingY = podLandingY
	pod.position = to_local(cannon.global_position + Vector2(0.0, podSpawnOffset))
	pod.destroyed.connect(onPodDestroyed)
	pod.docked.connect(onPodDocked)
	add_child(pod)

	podsInFlight[lane] = pod
	kickCannon(cannon)
	podLaunched.emit(pod)
	return pod


func onPodDestroyed(pod: AlienPod) -> void:
	podsInFlight.erase(pod.lane)
	podShotDown.emit(pod.lane)


func onPodDocked(pod: AlienPod) -> void:
	podsInFlight.erase(pod.lane)
	for i in aliensPerPod:
		# Spread extra aliens out a little so they don't stack.
		var spread := (i - (aliensPerPod - 1) / 2.0) * 10.0
		spawnAlien(boardingPoints[pod.lane].global_position.x + spread)


func spawnAlien(x: float) -> Alien:
	var alien: Alien = alienScene.instantiate()
	alien.position = to_local(Vector2(x, boardingY))
	add_child(alien)
	alienBoarded.emit(alien)
	return alien


func getAlienCount() -> int:
	return get_tree().get_nodes_in_group("aliens").size()


## Enemy cannons point down, so the recoil pushes them up for a moment.
func kickCannon(cannon: Node2D) -> void:
	if not cannonRestY.has(cannon):
		cannonRestY[cannon] = cannon.position.y
	var restY: float = cannonRestY[cannon]
	cannon.position.y = restY - 4.0
	create_tween().tween_property(cannon, "position:y", restY, 0.35)
