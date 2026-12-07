extends Sprite2D

var Health := 4

@export var hitHalfSize := Vector2(10.0, 13.0)

signal destroyed

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if checkBoltHit():
		return;
	

func checkBoltHit() -> bool:
	for bolt in get_tree().get_nodes_in_group("playerBolts"):
		if bolt.is_queued_for_deletion():
			continue
		var offset: Vector2 = bolt.global_position - global_position
		if absf(offset.x) <= hitHalfSize.x and absf(offset.y) <= hitHalfSize.y:
			bolt.queue_free()
			if (Health > 0):
				Health -= 1
				frame = 4 - Health
				if (Health == 0):
					destroyed.emit()
			
			return true
	return false
