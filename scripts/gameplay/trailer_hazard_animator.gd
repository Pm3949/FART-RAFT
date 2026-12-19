@tool
class_name TrailerHazardAnimator
extends Node3D
## Animates trailer-style hazards: swinging pendulums, spinning crosses, rollers, and bobbing mines.
## Supports an optional stationary SupportFrame gantry whose pillar span adjusts per track width.

enum MotionMode { PENDULUM_Z, SPIN_Y, SPIN_X_ROLLER, BOB_Y }

@export var mode: MotionMode = MotionMode.SPIN_Y
@export var speed: float = 1.8
@export var amplitude: float = 1.0
@export var phase_offset: float = 0.0
@export var target_node_path: NodePath = NodePath("")

@export_group("Gantry Support Frame")
@export var gantry_left_x: float = -10.2:
	set(value):
		gantry_left_x = minf(value, -2.0)
		_update_gantry_layout()
@export var gantry_right_x: float = 10.2:
	set(value):
		gantry_right_x = maxf(value, 2.0)
		_update_gantry_layout()
@export var gantry_pillar_bottom_y: float = -10.6:
	set(value):
		gantry_pillar_bottom_y = minf(value, -2.0)
		_update_gantry_layout()

var _time: float = 0.0
var _base_pos: Vector3 = Vector3.ZERO
var _base_rot: Vector3 = Vector3.ZERO
var _motion_target: Node3D = null


func _ready() -> void:
	_motion_target = get_node_or_null(target_node_path) as Node3D if not target_node_path.is_empty() else self
	if _motion_target == null:
		_motion_target = self
	_base_pos = _motion_target.position
	_base_rot = _motion_target.rotation
	_time = phase_offset
	_update_gantry_layout()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or _motion_target == null:
		return
	var mult: float = 1.0
	var session := get_node_or_null("/root/SessionState")
	if session and session.has_method("get_difficulty_hazard_multiplier"):
		mult = float(session.call("get_difficulty_hazard_multiplier"))
	_time += delta * speed * mult
	match mode:
		MotionMode.PENDULUM_Z:
			_motion_target.rotation.z = _base_rot.z + sin(_time) * amplitude
		MotionMode.SPIN_Y:
			_motion_target.rotation.y = _base_rot.y + _time
		MotionMode.SPIN_X_ROLLER:
			_motion_target.rotation.x = _base_rot.x + _time
		MotionMode.BOB_Y:
			_motion_target.position.y = _base_pos.y + sin(_time) * amplitude
			_motion_target.rotation.y = _base_rot.y + _time * 0.4


func _update_gantry_layout() -> void:
	var frame := get_node_or_null(^"SupportFrame") as Node3D
	if frame == null:
		return

	const BEAM_Y: float = 0.35
	const BEAM_TOP_Y: float = 0.80
	var span: float = maxf(4.0, gantry_right_x - gantry_left_x)
	var center_x: float = (gantry_left_x + gantry_right_x) * 0.5
	var pillar_height: float = maxf(2.0, BEAM_TOP_Y - gantry_pillar_bottom_y)
	var pillar_mid_y: float = (BEAM_TOP_Y + gantry_pillar_bottom_y) * 0.5

	_set_pillar_node(frame.get_node_or_null(^"LeftPillar") as Node3D, gantry_left_x, pillar_mid_y, pillar_height)
	_set_pillar_node(frame.get_node_or_null(^"RightPillar") as Node3D, gantry_right_x, pillar_mid_y, pillar_height)
	_set_x_pos(frame.get_node_or_null(^"LeftBase") as Node3D, gantry_left_x)
	_set_x_pos(frame.get_node_or_null(^"RightBase") as Node3D, gantry_right_x)
	_set_x_pos(frame.get_node_or_null(^"LeftCap") as Node3D, gantry_left_x)
	_set_x_pos(frame.get_node_or_null(^"RightCap") as Node3D, gantry_right_x)

	var top_beam := frame.get_node_or_null(^"TopBeam") as Node3D
	if top_beam:
		top_beam.position = Vector3(center_x, BEAM_Y, 0.0)
		top_beam.scale = Vector3(span + 1.5, 1.0, 1.0)

	var top_trim := frame.get_node_or_null(^"TopBeamTrim") as Node3D
	if top_trim:
		top_trim.position = Vector3(center_x, BEAM_TOP_Y + 0.09, 0.0)
		top_trim.scale = Vector3(span + 1.7, 1.0, 1.0)

	var col_l := frame.get_node_or_null(^"LeftPillarCol") as CollisionShape3D
	if col_l:
		col_l.position = Vector3(gantry_left_x, pillar_mid_y, 0.0)
	var col_r := frame.get_node_or_null(^"RightPillarCol") as CollisionShape3D
	if col_r:
		col_r.position = Vector3(gantry_right_x, pillar_mid_y, 0.0)
	var col_b := frame.get_node_or_null(^"TopBeamCol") as CollisionShape3D
	if col_b and col_b.shape is BoxShape3D:
		if not col_b.has_meta(&"unique_shape"):
			col_b.shape = (col_b.shape as BoxShape3D).duplicate()
			col_b.set_meta(&"unique_shape", true)
		col_b.position = Vector3(center_x, BEAM_Y, 0.0)
		(col_b.shape as BoxShape3D).size = Vector3(span + 1.5, 1.0, 1.15)


func _set_pillar_node(node: Node3D, x_pos: float, mid_y: float, height: float) -> void:
	if node == null:
		return
	node.position = Vector3(x_pos, mid_y, 0.0)
	node.scale = Vector3(1.0, height, 1.0)


func _set_x_pos(node: Node3D, x_pos: float) -> void:
	if node == null:
		return
	node.position.x = x_pos
