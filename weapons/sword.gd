extends Weapon
var side : int = 0


func _input(event: InputEvent) -> void:
	if !is_multiplayer_authority(): return
	
	if event.is_action_pressed("attack"):
		if side == 0: create_tween().tween_property(self, "rotation.y", 90, 0.5)
		else: create_tween().tween_property(self, "rotation.y", 0, 0.5)
