extends Weapon
var side : bool = false


func _input(event: InputEvent) -> void:
	if !is_multiplayer_authority(): return
	
	if event.is_action_pressed("attack"):
		if side == false: $AnimationPlayer.play("animation")
		else: pass
		side = !side
