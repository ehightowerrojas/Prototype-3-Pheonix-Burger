extends Sprite2D


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	frame = 0


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass


func _on_ship_module_destroyed() -> void:
	frame = 1
