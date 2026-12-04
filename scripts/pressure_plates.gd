extends Area2D

signal plate_stepped_on(plate);

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	body_entered.connect(_on_body_entered);

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	pass
	
func _on_body_entered(body:Node) -> void:
	if body.is_in_group("player"):
		plate_stepped_on.emit(self);
	
