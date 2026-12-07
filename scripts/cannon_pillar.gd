extends Sprite2D
@export var starting_stage = 0
@export var move_speed = 0.5
var current_stage = 0
var max_stages= 4
var move_amount = 22
var is_moving = false
signal fullyLoaded(cannonData)
@export_group("Random Reset Settings")
@export_range(0.0, 1.0) var lower_stage_chance = 0.5
@export_range(0.0, 1.0) var higher_stage_chance = 0.5
@export var possible_reset_stages: Array[int] = [0, 1]
var is_resetting = false
@onready var crush_area: Area2D = $CrushArea



# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	current_stage = starting_stage # Replace with function body.
	frame = current_stage


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(_delta):
	#if Input.is_action_just_pressed("DemoReload"):
		#if current_stage < max_stages and not is_moving:
			#move_pillar()
		#elif (current_stage == max_stages and not is_moving):
			#reset_pillar()
			
func move_pillar():
	is_moving = true
	current_stage += 1
	
	var tween = create_tween()
	tween.tween_property(self, "position:y", position.y - move_amount, move_speed)
	
	await tween.finished
	frame = current_stage
	is_moving = false
	
	if (current_stage == 4):
		reset_pillar()
	
func reset_pillar():
	fullyLoaded.emit()
	is_moving = true
	is_resetting = true
	
	var reset_stage = get_random_reset_stage()
	
	while current_stage != reset_stage:
		if current_stage > reset_stage:
			current_stage -= 1
			frame = current_stage
			var tween = create_tween()
			tween.tween_property(self, "position:y", position.y + move_amount, move_speed/2)
			await tween.finished
		
		elif current_stage < reset_stage:
			current_stage += 1
			frame = current_stage

			var tween = create_tween()
			tween.tween_property(self, "position:y", position.y - move_amount, move_speed/2)
			await tween.finished
	is_moving = false
	is_resetting = false
	
func get_random_reset_stage() -> int:
	var total_chance = lower_stage_chance + higher_stage_chance
	
	if total_chance <= 0:
		return starting_stage
		
	var random_number = randf() * total_chance
	
	if random_number < lower_stage_chance:
		return possible_reset_stages[0]
	else:
		return possible_reset_stages[1]

func _on_plate_stepped_on(plate: Variant) -> void:
	print("we're having some collision")
	print(current_stage)
	if plate.is_in_group("TopGuns"):
		if (is_moving == false && current_stage == 3):
			move_pillar()
	elif plate.is_in_group("TopMidGuns"):
		if (is_moving == false && current_stage == 2):
			move_pillar()
	elif plate.is_in_group("LowMidGuns"):
		if (is_moving == false && current_stage == 1):
			move_pillar()
	elif plate.is_in_group("BottomGuns"):
		if (is_moving == false && current_stage == 0):
			move_pillar()
		
	else:
		pass

func _physics_process(_delta):
	if is_resetting:
		for body in crush_area.get_overlapping_bodies():
			if body.is_in_group("aliens"):
				body.queue_free()
