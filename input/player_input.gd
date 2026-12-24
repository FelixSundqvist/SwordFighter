class_name PlayerInput
extends RefCounted
## Turns the input map (Project Settings) into fighter commands.


static func drive(fighter: Fighter, camera_yaw: float) -> void:
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	fighter.move_dir = Vector3(v.x, 0.0, v.y).rotated(Vector3.UP, camera_yaw)
	# A click on the tuning panel is not a fight command.
	var on_ui: bool = fighter.get_viewport().gui_get_hovered_control() != null
	var clicked: bool = (
		on_ui
		and (
			Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
			or Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		)
	)
	fighter.block_held = Input.is_action_pressed("block") and not clicked
	fighter.heavy_held = Input.is_action_pressed("heavy") and not clicked
	for action: StringName in [&"light", &"heavy", &"dodge", &"block", &"jump"]:
		if Input.is_action_just_pressed(action) and not clicked:
			fighter.press(action)
