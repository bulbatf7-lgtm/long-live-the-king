class_name Player extends CharacterBody3D


## Movement Related
var input_direction : Vector2
var speed : int = 5
var jump_velocity : int = 4

## Camera Related
var sensitivity : float = 0.0025
@onready var head = $Head
@onready var camera = $Head/Camera3D

var paused : bool = false

## Combat
var max_health : float = 20.0
var health : float = 20.0



func _enter_tree() -> void:
	set_multiplayer_authority(name.to_int())

func _ready() -> void:
	if !is_multiplayer_authority(): return
	$player.hide()
	$UI/Health.max_value = max_health
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.make_current()




func _input(event: InputEvent) -> void:
	if !is_multiplayer_authority(): return
	
	if event is InputEventMouseMotion and paused == false:
		rotate_y(-event.relative.x * sensitivity * 0.4)
		head.rotate_x(-event.relative.y * sensitivity * 0.4)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-65.0), deg_to_rad(65.0))
	
	if Input.is_action_just_pressed("pause"): 
		paused = !paused
		if paused == true: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED



func _physics_process(delta: float) -> void:
	if !is_multiplayer_authority(): return
	
	if not is_on_floor():
		velocity += get_gravity() * delta
	
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity
	
	var input_dir := Input.get_vector("left", "right", "up", "down")
	var direction := (transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if direction:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		velocity.x = move_toward(velocity.x, 0, speed)
		velocity.z = move_toward(velocity.z, 0, speed)
	
	move_and_slide()
	if is_multiplayer_authority(): $UI/Health.value = health



@rpc("any_peer", "call_remote", "reliable")
func _on_damaged():
	health -= 5
