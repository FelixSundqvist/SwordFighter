class_name LevelHead
extends SkeletonModifier3D
## Keeps the head straight over whatever the body and its clip do. Only drawn.

var _fighter: Node3D
var _head: int = -1
## The head at rest, as seen by the fighter.
var _level: Basis


## Call while the body still stands upright.
func setup(fighter: Node3D) -> void:
	_fighter = fighter
	var skeleton: Skeleton3D = get_skeleton()
	_head = skeleton.find_bone("head")
	if _head < 0:
		push_error("No head bone to keep level")
		return
	var rest: Basis = skeleton.get_bone_global_rest(_head).basis
	_level = fighter.global_basis.inverse() * skeleton.global_basis.orthonormalized() * rest


func _process_modification_with_delta(_delta: float) -> void:
	if _head < 0:
		return
	var skeleton: Skeleton3D = get_skeleton()
	var pose: Transform3D = skeleton.get_bone_global_pose(_head)
	var into: Basis = skeleton.global_basis.orthonormalized().inverse()
	pose.basis = into * _fighter.global_basis * _level
	skeleton.set_bone_global_pose(_head, pose)
