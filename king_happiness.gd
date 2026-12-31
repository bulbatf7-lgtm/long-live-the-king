extends CanvasLayer
var happiness : int = 50



@rpc("any_peer", "call_local", "reliable", 0)
func add_happiness(happiness_gain):
	happiness += happiness_gain
	$Bar.value = happiness
	if happiness >= 100:
		happiness = 100
		$Bar.hide()
		$BarCompleted.show()

@rpc("any_peer", "call_local", "reliable", 0)
func remove_happiness(happiness_loss):
	happiness -= happiness_loss
	$Bar.value = happiness
	
	$Bar.show()
	$BarCompleted.hide()
	if happiness <= 0:
		print("YOU LOSE")



func _physics_process(_delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		add_happiness.rpc(10)
	elif Input.is_action_just_pressed("attack"):
		remove_happiness.rpc(10)
