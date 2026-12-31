class_name Weapon extends Area3D
@export var damage : float = 1.0



func _ready() -> void:
	body_entered.connect(hit)



func hit(body):
	if body is Player:
		body._on_damaged.rpc()
	#elif body is Enemy:
	#	pass
