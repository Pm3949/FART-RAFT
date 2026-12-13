class_name TrackCheckpoint
extends RaftTrigger
## Checkpoint ring that emits a signal the first time a raft passes through.

signal checkpoint_reached(checkpoint_index: int, raft_body: Node3D)

const IDLE_COLOR := Color(0.2, 0.85, 1.0, 0.85)
const IDLE_EMISSION := Color(0.1, 0.7, 0.95, 1.0)
const ACTIVE_COLOR := Color(0.2, 1.0, 0.45, 0.85)
const ACTIVE_EMISSION := Color(0.15, 0.9, 0.35, 1.0)

@export var checkpoint_index: int = 0

var _activated: bool = false
var _ring_mesh: MeshInstance3D
var _ring_material: StandardMaterial3D


func _ready() -> void:
	super()
	_ring_mesh = get_node_or_null(^"ArchRing") as MeshInstance3D
	_setup_ring_material()
	_apply_visual_state()


func reset_checkpoint() -> void:
	_activated = false
	_apply_visual_state()


func is_activated() -> bool:
	return _activated


func _on_raft_entered(raft: Node3D) -> void:
	if _activated:
		return
	_activated = true
	_apply_visual_state()
	checkpoint_reached.emit(checkpoint_index, raft)


## Every checkpoint instance shares the material baked into the scene file, so
## recolouring it directly would turn ALL checkpoints green at once. Give each
## instance its own copy instead.
func _setup_ring_material() -> void:
	if not _ring_mesh or not _ring_mesh.mesh:
		return
	var source := _ring_mesh.get_active_material(0) as StandardMaterial3D
	_ring_material = source.duplicate() as StandardMaterial3D if source else StandardMaterial3D.new()
	_ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_material.emission_enabled = true
	_ring_mesh.set_surface_override_material(0, _ring_material)


func _apply_visual_state() -> void:
	if not _ring_material:
		return
	_ring_material.albedo_color = ACTIVE_COLOR if _activated else IDLE_COLOR
	_ring_material.emission = ACTIVE_EMISSION if _activated else IDLE_EMISSION
