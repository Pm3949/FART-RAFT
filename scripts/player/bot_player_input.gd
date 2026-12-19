class_name BotPlayerInput
extends PlayerInput
## Physics-driven AI bot. It decides ONLY when to fart.
##
## Instead of hard-coding "back seat = accelerate", every bot asks the same two questions each
## decision tick, using its seat's REAL push direction in the world:
##   1. Translation: "I want my velocity to change by dv. Does my push help?"  (cos(push, dv) high)
##   2. Rotation:    "I want to turn the raft a bit. Does my fart torque help?" (sign of o_w . right)
## Roles (accelerate / brake / steer) therefore EMERGE and keep working while the raft spins.
## Four bots on one raft cooperate without talking to each other.

@export var rest_threshold: float = 28.0
@export var resume_threshold: float = 60.0
## Base look-ahead for needle hazards in metres (grows with speed).
@export var hazard_brake_distance: float = 16.0
## Velocity change (m/s) smaller than this is ignored (stops jittery farting).
@export var steer_deadzone: float = 0.22
@export var cruise_speed: float = 6.5
## Sideways correction speed (m/s) per metre away from the track centre line.
@export var centerline_gain: float = 0.8
## Minimum cos(angle) between this seat's push and the wanted velocity change.
@export_range(0.1, 0.95, 0.05) var push_alignment: float = 0.55

## Raft heading error (radians, folded to +-45 deg) before bots start rotating it back.
@export var heading_tolerance: float = 0.24
## Spin rate (rad/s) above which bots counter-steer to stop the raft whirling.
@export var spin_tolerance: float = 0.9
## A push that would drive the raft into a solid wall closer than this (m, from the raft centre) is skipped.
## Keep it below half the narrowest lane (~4 m) or bots in tight lanes could not steer at all.
@export var wall_probe_distance: float = 3.4

## Narrowest gap (m) the bots will try to drive through. The raft is 4.2 m wide.
@export var lane_width_needed: float = 5.6

## Metres of travel during which a raft is "in" a hazard row (raft 4.6 m + hazard 2.2 m), the speed
## we expect to launch at, and how many moments of that crossing we check.
## When a row is closed, wait this far (m, centre to hazard face) in front of it: the raft's nose is
## 2.5 m ahead of its centre, tilted track sections eat another metre, and waves nudge it forward.
const HOLD_DISTANCE: float = 5.5
## The raft's FRONT edge meets a hazard this much (m) before its centre does.
const RAFT_HALF_LENGTH: float = 2.5
const EXPOSURE_LENGTH: float = 7.0
const LAUNCH_SPEED: float = 4.2
const CROSSING_SAMPLES: int = 9
const WALL_PROBE_MASK: int = 1
const MAX_WALL_SCAN: float = 22.0

var _raft: RaftController
var _fart: FartPropulsion
var _coordinator: TrackMatchCoordinator
var _leader_player: PlayerController
var _seat_idx: int = 0
var _resting: bool = false
var _reaction_timer: float = 0.0
var _stall_time: float = 0.0


func configure(
	raft: RaftController,
	fart: FartPropulsion,
	coordinator: TrackMatchCoordinator,
	seat_idx: int,
	leader_player: PlayerController = null
) -> void:
	_raft = raft
	_fart = fart
	_coordinator = coordinator
	_leader_player = leader_player
	_seat_idx = seat_idx


func set_leader_player(leader: PlayerController) -> void:
	_leader_player = leader


func sample_input(delta: float) -> PlayerInputData:
	if not _raft or not is_instance_valid(_raft):
		_snapshot.reset()
		return _snapshot

	_reaction_timer += delta
	if _reaction_timer < SessionState.get_bot_reaction_interval():
		return _snapshot # hold the previous decision between thinking ticks
	_reaction_timer = 0.0
	_stall_time = _stall_time + SessionState.get_bot_reaction_interval() if _raft.get_horizontal_speed() < 0.4 else 0.0

	if _fart:
		if _fart.is_overheated or _fart.stamina < rest_threshold:
			_resting = true
		elif _fart.stamina >= resume_threshold:
			_resting = false

	# Solo practice: wait until the human starts pressing buttons.
	if _leader_player and is_instance_valid(_leader_player):
		var leader_in: PlayerInput = _leader_player.get_input_provider()
		if leader_in:
			var l_snap: PlayerInputData = leader_in.get_latest_input()
			if not l_snap.fart and l_snap.aim.length_squared() < 0.01:
				_snapshot.reset()
				return _snapshot

	if _resting:
		_snapshot.reset()
		return _snapshot

	var wants_fart: bool = _decide()
	var wants_boost: bool = wants_fart and _fart != null and _fart.stamina > 80.0 \
			and _forward_speed() < 4.0
	_snapshot.set_values(Vector2.ZERO, wants_fart, wants_boost, false)
	return _snapshot


func _forward_speed() -> float:
	var vel := Vector3(_raft.linear_velocity.x, 0.0, _raft.linear_velocity.z)
	return vel.dot(_raft.get_track_forward_direction())


func _decide() -> bool:
	var fwd: Vector3 = _raft.get_track_forward_direction()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var vel := Vector3(_raft.linear_velocity.x, 0.0, _raft.linear_velocity.z)

	# ---- where do we want to go, and how fast?
	var speed_goal: float = cruise_speed
	var lateral_off: float = _coordinator.get_lateral_offset() if _coordinator else 0.0
	var lateral_vel: float = -clampf(lateral_off * centerline_gain, -3.0, 3.0) # default: hug the centre line

	var plan: Dictionary = _plan_lane(fwd, right, vel.length())
	if plan["has_hazard"]:
		var gap: float = plan["gap"]
		if plan["has_lane"]:
			# Steer for the middle of the open lane; slow down if that is a big move and the row is close.
			var move: float = plan["lane_offset"]
			lateral_vel = clampf(move * centerline_gain * 1.6, -3.5, 3.5)
			# A sideways move takes time: the bigger it is, the slower we approach, so we arrive in the lane.
			# (Once in the lane we hold speed: crawling past a row makes the crossing outlast the open window.)
			speed_goal = clampf(cruise_speed - absf(move) * 0.6, 3.2, cruise_speed)
		else:
			speed_goal = clampf((gap - HOLD_DISTANCE) * 1.2, 0.0, cruise_speed) # fully closed: stop and wait
	var wanted_vel: Vector3 = fwd * speed_goal + right * lateral_vel
	var dv: Vector3 = wanted_vel - vel
	var dv_dir: Vector3 = dv.normalized() if dv.length() > 0.001 else Vector3.ZERO

	var push: Vector3 = -_raft.get_seat_outward_world(_seat_idx)
	var alignment: float = push.dot(dv_dir)
	var into_wall: bool = _pushes_into_wall(push)

	# ---- 1. translation: does my push help?
	if dv.length() > steer_deadzone and alignment > push_alignment and not into_wall:
		return true

	# ---- 2. rotation: only when the raft is whirling or badly crooked, and only if my fart
	#         doesn't fight the movement we need and doesn't just shove us into a wall.
	var want_yaw: float = _yaw_command(fwd)
	if want_yaw != 0.0 and alignment > -0.25 and not into_wall:
		var o_w: Vector3 = _raft.get_seat_outward_world(_seat_idx)
		if o_w.dot(right) * signf(want_yaw) > 0.7:
			return true
	return false


## Desired yaw torque direction (+ = turn left / counter-clockwise from above), or 0 = leave it.
## A square raft is "aligned" at any multiple of 90 degrees, so the heading error is folded into +-45 deg.
func _yaw_command(fwd: Vector3) -> float:
	var spin: float = _raft.angular_velocity.y
	if absf(spin) > spin_tolerance:
		return -signf(spin) # whirling: counter-steer
	var raft_fwd: Vector3 = -_raft.global_basis.z
	raft_fwd.y = 0.0
	if raft_fwd.length_squared() < 0.0001:
		return 0.0
	var err: float = raft_fwd.normalized().signed_angle_to(fwd, Vector3.UP)
	err = fposmod(err + PI * 0.25, PI * 0.5) - PI * 0.25
	# PD control: aim to turn toward the target heading, but not while already turning that way fast.
	if absf(err) > heading_tolerance * 0.5 and not (spin * err > 0.0 and absf(spin) > 0.5 * spin_tolerance):
		return signf(err)
	return 0.0


## True if a solid wall / rock stands right in the direction this seat would push the raft.
func _pushes_into_wall(push_dir: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = _raft.get_world_3d().direct_space_state
	var from: Vector3 = _raft.global_position + Vector3(0.0, 0.4, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + push_dir.normalized() * wall_probe_distance, WALL_PROBE_MASK)
	query.exclude = [_raft.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	return not hit.is_empty() and hit["collider"] is StaticBody3D


## Looks at the ARMED needle hazards just ahead and works out where the raft can get through.
## Returns {has_hazard, gap (m to the nearest hazard face), has_lane, lane_offset (m, + = to the right)}.
## Long side walls count too, so "free lane" always means "between the walls AND the spikes".
## Sunken pistons are ignored (monitoring is off), so a gate that is open is simply not seen.
func _plan_lane(fwd: Vector3, right: Vector3, speed: float, shift: float = 0.0) -> Dictionary:
	var result := {"has_hazard": false, "gap": 99.0, "has_lane": true, "lane_offset": 0.0}
	var look: float = hazard_brake_distance + speed * 1.4
	var blocked: Array[Vector2] = [] # lateral intervals, relative to the raft
	var nearest: float = INF
	var origin: Vector3 = _raft.global_position
	for node: Node in get_tree().get_nodes_in_group("needle_hazard"):
		var area := node as Area3D
		if not area:
			continue
		# A piston that is sunk RIGHT NOW may rise during our crossing, so it must stay on the radar.
		# Only a static hazard that is switched off can be ignored.
		if not area.monitoring and _find_mover(area) == null:
			continue
		var shape_node: CollisionShape3D = _find_collision_shape(area)
		if not shape_node or not shape_node.shape:
			continue
		var xf: Transform3D = shape_node.global_transform
		var u: Vector3 = xf.basis.x.normalized()
		var v: Vector3 = xf.basis.z.normalized()
		var hx: float = 0.0
		var hz: float = 0.0
		if shape_node.shape is BoxShape3D:
			var box := shape_node.shape as BoxShape3D
			hx = box.size.x * 0.5 * xf.basis.x.length()
			hz = box.size.z * 0.5 * xf.basis.z.length()
		elif shape_node.shape is SphereShape3D:
			var r: float = (shape_node.shape as SphereShape3D).radius * maxf(xf.basis.x.length(), xf.basis.z.length())
			hx = r
			hz = r
		else:
			continue
		var rel: Vector3 = xf.origin - origin
		var a_c: float = rel.dot(fwd)
		var b_c: float = rel.dot(right)
		var r_a: float = hx * absf(u.dot(fwd)) + hz * absf(v.dot(fwd))
		var r_b: float = hx * absf(u.dot(right)) + hz * absf(v.dot(right))
		var near_face: float = a_c - r_a
		if a_c + r_a > -1.0 and near_face < look:
			var assumed: float = maxf(speed, LAUNCH_SPEED) # from a standstill we accelerate to about this
			var span: Vector2 = _blocked_span_over_crossing(area, Vector2(b_c - r_b, b_c + r_b), right, maxf(near_face - RAFT_HALF_LENGTH, 0.0) / assumed + shift, EXPOSURE_LENGTH / assumed + 0.5)
			if span.x <= span.y:
				blocked.append(span)
			nearest = minf(nearest, maxf(near_face, 0.0))
	if nearest == INF:
		return result
	result["has_hazard"] = true
	result["gap"] = nearest

	# Walls left and right of the raft bound the channel.
	var left_lat: float = -_wall_distance(-right)
	var right_lat: float = _wall_distance(right)
	blocked.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
	# Stuck for a while? Be braver: accept a lane up to 0.8 m narrower (never below the raft's 4.2 m + margin).
	var stall_relief: float = clampf((_stall_time - 3.0) * 0.4, 0.0, 0.8)
	var best_center: float = 0.0
	var best_cost: float = INF
	var cursor: float = left_lat
	var free: Array[Vector2] = []
	for b: Vector2 in blocked:
		if b.x > cursor:
			free.append(Vector2(cursor, minf(b.x, right_lat)))
		cursor = maxf(cursor, b.y)
	if cursor < right_lat:
		free.append(Vector2(cursor, right_lat))
	for f: Vector2 in free:
		if f.y - f.x >= lane_width_needed - stall_relief:
			var center: float = (f.x + f.y) * 0.5
			if absf(center) < best_cost:
				best_cost = absf(center)
				best_center = center
	result["has_lane"] = best_cost < INF
	result["lane_offset"] = best_center
	return result


## Lateral interval a hazard will block while the raft crosses it, i.e. from `eta` until
## `CROSSING_TIME` later. Returns an empty (x > y) span if it will be harmless the whole time.
## Moving hazards are predicted exactly; static ones are simply as they are.
func _blocked_span_over_crossing(area: Area3D, now_span: Vector2, right: Vector3, eta: float, crossing_time: float) -> Vector2:
	var mover: HazardMover = _find_mover(area)
	if not mover:
		return now_span
	var lo: float = INF
	var hi: float = -INF
	for k: int in range(CROSSING_SAMPLES):
		var dt: float = eta - 0.2 + crossing_time * float(k) / float(CROSSING_SAMPLES - 1)
		if not mover.predict_armed(dt):
			continue
		var shift: float = mover.predict_offset(dt).dot(right)
		lo = minf(lo, now_span.x + shift)
		hi = maxf(hi, now_span.y + shift)
	return Vector2(lo, hi)


func _find_collision_shape(area: Area3D) -> CollisionShape3D:
	var direct := area.get_node_or_null(^"CollisionShape3D") as CollisionShape3D
	if direct:
		return direct
	for c: Node in area.get_children():
		if c is CollisionShape3D:
			return c as CollisionShape3D
	return null


func _find_mover(node: Node) -> HazardMover:
	var n: Node = node.get_parent()
	for i: int in range(3):
		if n == null:
			return null
		if n is HazardMover:
			return n as HazardMover
		n = n.get_parent()
	return null


## Distance from the raft to the nearest solid wall in `dir` (capped), minus a small margin.
func _wall_distance(dir: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = _raft.get_world_3d().direct_space_state
	var from: Vector3 = _raft.global_position + Vector3(0.0, 0.4, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + dir.normalized() * MAX_WALL_SCAN, WALL_PROBE_MASK)
	query.exclude = [_raft.get_rid()]
	var hit: Dictionary = space.intersect_ray(query)
	if hit.is_empty() or not (hit["collider"] is StaticBody3D):
		return MAX_WALL_SCAN
	return maxf((hit["position"] as Vector3).distance_to(from) - 0.3, 0.5)