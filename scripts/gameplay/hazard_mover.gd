class_name HazardMover
extends Node3D
## Moves, rotates or "pops up" whatever hazard is placed under it (usually a NeedleWall).
## Everything is a pure function of time, so every player in an online match can see the same
## motion if they share [method set_time]. Put the hazard as a CHILD of this node.
##
## Modes:
##   SLIDE  - glides back and forth along [member axis] (sine wave), +-[member distance].
##   SPIN   - rotates around Y at [member spin_degrees_per_second] (a sweeper).
##   PISTON - rises out of the water, stays up, sinks again. While sunk it is switched OFF
##            (no collision, no kill), so rafts can cross it safely.

enum Mode { SLIDE, SPIN, PISTON }

@export var mode: Mode = Mode.SLIDE
## Direction of motion in this node's local space (SLIDE / PISTON).
@export var axis: Vector3 = Vector3.RIGHT
## SLIDE: amplitude. PISTON: how far it sinks when retracted.
@export var distance: float = 4.0
## Seconds for one full cycle.
@export_range(0.5, 30.0, 0.1) var period: float = 5.0
## Starting offset inside the cycle, 0..1. Use different values to make hazards alternate.
@export_range(0.0, 1.0, 0.01) var phase: float = 0.0
@export var spin_degrees_per_second: float = 45.0
## PISTON: share of the cycle spent fully up.
@export_range(0.05, 0.9, 0.01) var extended_ratio: float = 0.4
## PISTON: share of the cycle used for each rise / sink animation.
@export_range(0.02, 0.3, 0.01) var ramp_ratio: float = 0.1
## PISTON: below this "retraction" value the hazard counts as armed (dangerous).
const ARMED_BELOW: float = 0.5

var _time: float = 0.0
var _base: Transform3D
var _armed: bool = true
var _bodies: Array[CollisionObject3D] = []
var _body_layers: Dictionary = {} # CollisionObject3D -> original collision_layer


func _ready() -> void:
	_base = transform
	_time = 0.0
	if mode == Mode.PISTON:
		for node: Node in find_children("*", "CollisionObject3D", true, false):
			var body := node as CollisionObject3D
			_bodies.append(body)
			_body_layers[body] = body.collision_layer
	_apply(0.0)


func _physics_process(delta: float) -> void:
	_time += delta * SessionState.get_difficulty_hazard_multiplier()
	_apply(_time)


func set_time(seconds: float) -> void:
	_time = seconds
	_apply(_time)


func get_time() -> float:
	return _time


## 0 = fully extended (up), 1 = fully retracted (sunk). Public so tracks/UI can preview it.
func piston_retraction(t: float) -> float:
	var u: float = fposmod(t / period + phase, 1.0)
	var ext: float = extended_ratio
	var ramp: float = ramp_ratio
	if u < ext:
		return 0.0
	if u < ext + ramp:
		return smoothstep(0.0, 1.0, (u - ext) / ramp)
	if u < 1.0 - ramp:
		return 1.0
	return 1.0 - smoothstep(0.0, 1.0, (u - (1.0 - ramp)) / ramp)


## ---- Prediction API (used by bots, and handy for UI hints / telegraphing) ----
## Everything here is a pure function of time, so it is exact, not a guess.

## Will the hazard be dangerous `seconds_from_now` seconds from now?
func predict_armed(seconds_from_now: float) -> bool:
	var t: float = _time + seconds_from_now * SessionState.get_difficulty_hazard_multiplier()
	if mode == Mode.PISTON:
		return piston_retraction(t) < ARMED_BELOW
	return true


## Where the hazard will be, relative to where it is now (world space).
func predict_offset(seconds_from_now: float) -> Vector3:
	var t: float = _time + seconds_from_now * SessionState.get_difficulty_hazard_multiplier()
	var now_local: Vector3 = _local_offset_at(_time)
	var then_local: Vector3 = _local_offset_at(t)
	var parent_basis: Basis = (get_parent() as Node3D).global_basis if get_parent() is Node3D else Basis.IDENTITY
	return parent_basis * (_base.basis * (then_local - now_local))


func _local_offset_at(t: float) -> Vector3:
	match mode:
		Mode.SLIDE:
			return axis.normalized() * distance * sin(TAU * (t / period + phase))
		Mode.PISTON:
			return axis.normalized() * distance * piston_retraction(t)
	return Vector3.ZERO


func _apply(t: float) -> void:
	match mode:
		Mode.SLIDE:
			var s: float = sin(TAU * (t / period + phase))
			transform = _base * Transform3D(Basis(), axis.normalized() * distance * s)
		Mode.SPIN:
			var angle: float = deg_to_rad(spin_degrees_per_second) * t + TAU * phase
			transform = _base * Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO)
		Mode.PISTON:
			var r: float = piston_retraction(t)
			transform = _base * Transform3D(Basis(), axis.normalized() * distance * r)
			_set_armed(r < ARMED_BELOW)


## A sunk piston must not hurt anyone, even though it still exists underwater.
func _set_armed(armed: bool) -> void:
	if armed == _armed:
		return
	_armed = armed
	for body: CollisionObject3D in _bodies:
		if body is Area3D:
			(body as Area3D).set_deferred("monitoring", armed)
		else:
			body.set_deferred("collision_layer", _body_layers[body] if armed else 0)
