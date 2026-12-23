class_name DeadState
extends FighterState


func tick(_delta: float) -> void:
	fighter.velocity = Vector3.ZERO
