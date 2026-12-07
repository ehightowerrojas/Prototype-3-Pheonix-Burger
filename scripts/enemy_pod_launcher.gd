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

const alienPodScene := preload("res://scenes/AlienPod.tscn")
const alienScene := preload("res://scenes/Alien.tscn")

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

@export_group("Alien Navigation")
## Part of the ship interior the aliens can walk around in (global coords).
@export var navArea := Rect2(0.0, 60.0, 200.0, 192.0)
@export var navCellSize := 2.0       ## px; smaller = more precise around tight gaps
@export var navMargin := 0.0         ## extra px of clearance from walls (the gaps between floors are only 14-16 px wide)

var enemyCannons: Array[Node2D] = []
var boardingPoints: Array[Node2D] = []
var podsInFlight := {}       ## lane -> AlienPod
var cannonRestY := {}        ## enemy cannon -> its resting y, for the recoil kick
var launchTimer: Timer
var navGrid: AStarGrid2D = null      ## built the first time an alien asks for a path
var navFreeCells: Array[Vector2i] = []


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
	alien.nav = self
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


# --- Alien navigation -------------------------------------------------------
# A grid over the ship interior. A cell is walkable if an alien's body
# (plus navMargin) centred there doesn't overlap any StaticBody2D, so paths
# only go through gaps an alien actually fits through. Only static bodies
# count, so the chef, the aliens and the Area2Ds don't block anything.


## Builds the grid once. Call from _physics_process (it queries physics).
func ensureNav(bodySize: Vector2) -> void:
	if navGrid != null:
		return

	var cols := int(ceil(navArea.size.x / navCellSize))
	var rows := int(ceil(navArea.size.y / navCellSize))
	navGrid = AStarGrid2D.new()
	navGrid.region = Rect2i(0, 0, cols, rows)
	navGrid.cell_size = Vector2(navCellSize, navCellSize)
	navGrid.offset = navArea.position + Vector2(navCellSize, navCellSize) / 2.0
	navGrid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	navGrid.default_compute_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	navGrid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_MANHATTAN
	navGrid.update()

	var probe := RectangleShape2D.new()
	# Shave a hair off so an alien exactly touching a wall still counts as fitting.
	probe.size = bodySize + Vector2.ONE * (navMargin * 2.0 - 0.2)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = probe
	query.collision_mask = 1
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var space := get_world_2d().direct_space_state

	navFreeCells.clear()
	for y in rows:
		for x in cols:
			var cell := Vector2i(x, y)
			query.transform = Transform2D(0.0, navGrid.get_point_position(cell))
			var blocked := false
			for hit in space.intersect_shape(query, 8):
				if hit.collider is StaticBody2D:
					blocked = true
					break
			navGrid.set_point_solid(cell, blocked)
			if not blocked:
				navFreeCells.append(cell)


func randomNavPoint() -> Vector2:
	if navFreeCells.is_empty():
		return Vector2.ZERO
	return navGrid.get_point_position(navFreeCells.pick_random())


## 4-direction path from one point to another, trimmed down to just the
## corners. Empty if either end isn't reachable.
func findPath(fromPos: Vector2, toPos: Vector2) -> PackedVector2Array:
	if navGrid == null:
		return PackedVector2Array()
	var fromCell := nearestFreeCell(fromPos)
	var toCell := nearestFreeCell(toPos)
	if fromCell.x < 0 or toCell.x < 0:
		return PackedVector2Array()

	var raw := navGrid.get_point_path(fromCell, toCell)
	if raw.size() < 2:
		return raw
	var corners := PackedVector2Array([raw[0]])
	for i in range(1, raw.size() - 1):
		var into := (raw[i] - raw[i - 1]).sign()
		var outOf := (raw[i + 1] - raw[i]).sign()
		if into != outOf:
			corners.append(raw[i])
	corners.append(raw[raw.size() - 1])
	return corners


## Closest walkable cell to a point, searching outward a few cells.
## Returns (-1, -1) if nothing walkable is nearby.
func nearestFreeCell(pos: Vector2) -> Vector2i:
	var base := Vector2i(((pos - navArea.position) / navCellSize).floor())
	for radius in 8:
		for dy in range(-radius, radius + 1):
			for dx in range(-radius, radius + 1):
				if maxi(absi(dx), absi(dy)) != radius:
					continue
				var cell := base + Vector2i(dx, dy)
				if navGrid.is_in_boundsv(cell) and not navGrid.is_point_solid(cell):
					return cell
	return Vector2i(-1, -1)
