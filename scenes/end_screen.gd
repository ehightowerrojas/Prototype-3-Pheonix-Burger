extends ColorRect

var target_alpha: float = 0.5 
var fade_speed: float = 10
var game_end: bool = false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	modulate.a = 0.0


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if (game_end == true):
		Engine.time_scale = 0.2
		modulate.a = lerpf(modulate.a, target_alpha, fade_speed * delta)
	
	if (modulate.a >= target_alpha - 0.01):
		$EndGameText.visible = true;


func _on_controls_win_game() -> void:
	color = Color.GREEN
	game_end = true
	$EndGameText.text = "YOU WIN"
	


func _on_controls_lose_game() -> void:
	color = Color.RED
	game_end = true
	$EndGameText.text = "YOU LOSE"
