extends Weapon
var side : bool = false



func _input(event: InputEvent) -> void:
	if !is_multiplayer_authority(): return
	
	if event.is_action_pressed("attack"):
		if !side:
			$AnimationPlayer.play("animation")
		side = !side


func _on_animation_player_animation_finished(anim_name: StringName) -> void:
	if anim_name == "animation":
		$AnimationPlayer.play("RESET")
		side = !side
