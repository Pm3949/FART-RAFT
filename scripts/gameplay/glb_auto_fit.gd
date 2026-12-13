class_name GlbAutoFit
extends Node3D
## Scales and aligns an imported GLB to a target width/height and bottom Y offset.

signal fitted

const GLTF_ROOT_NAME: String = "GLTF_SceneRootNode"
const MIN_SIZE_SQ: float = 0.0001

@export var target_width: float = 4.2
@export var target_height: float = 0.0 ## If > 0, scales by height instead of width.
@export var bottom_y_offset: float = 0.0
@export var isolate_node_name: String = ""


## Keeps only [param keep_name] among the top-level nodes of a GLB and hides the rest.
static func isolate_child(scene_root: Node, keep_name: String) -> void:
	var gltf_root: Node = scene_root.find_child(GLTF_ROOT_NAME, true, false)
	if not gltf_root:
		return
	for child: Node in gltf_root.get_children():
		if child.name == keep_name:
			if child is Node3D:
				(child as Node3D).position = Vector3.ZERO
		else:
			if child is Node3D:
				(child as Node3D).visible = false # excluded from the bounds right away
			child.queue_free()


func _ready() -> void:
	if not isolate_node_name.is_empty():
		isolate_child(self, isolate_node_name)
	_fit_bounds.call_deferred()


func _fit_bounds() -> void:
	var boxes: Array[AABB] = []
	_collect_mesh_aabbs(self, Transform3D.IDENTITY, boxes)
	if boxes.is_empty():
		return

	var bounds: AABB = boxes[0]
	for i: int in range(1, boxes.size()):
		bounds = bounds.merge(boxes[i])
	if bounds.size.length_squared() < MIN_SIZE_SQ:
		return

	var s: float = 1.0
	if target_height > 0.0 and bounds.size.y > 0.0001:
		s = target_height / bounds.size.y
	elif target_width > 0.0:
		var widest: float = maxf(bounds.size.x, bounds.size.z)
		if widest > 0.0001:
			s = target_width / widest

	var center: Vector3 = bounds.get_center()
	scale = Vector3.ONE * s
	position = Vector3(-center.x * s, -bounds.position.y * s + bottom_y_offset, -center.z * s)
	fitted.emit()


## Gathers every visible mesh's bounds in this node's local space.
## Only meshes count, so lights or particles inside a GLB can't skew the fit.
func _collect_mesh_aabbs(node: Node, parent_xf: Transform3D, out: Array[AABB]) -> void:
	var xf: Transform3D = parent_xf
	if node != self and node is Node3D:
		var node_3d := node as Node3D
		if not node_3d.visible:
			return
		xf = parent_xf * node_3d.transform
	if node is MeshInstance3D:
		out.append(xf * (node as MeshInstance3D).get_aabb())
	for child: Node in node.get_children():
		_collect_mesh_aabbs(child, xf, out)
