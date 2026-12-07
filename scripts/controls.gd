extends Sprite2D

var health := 3;
var enemy_health := 4

signal winGame

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	frame = health


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if (enemy_health == 0):
		winGame.emit()
	
func lose_life() -> void:
	health -= 1;
	frame = health


func _on_enemy_ship_module_destroyed() -> void:
	enemy_health -= 1
