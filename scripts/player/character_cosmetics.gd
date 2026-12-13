class_name CharacterCosmetics
extends Node3D
## Procedural low-poly hats and glasses attached to a character's VisualRoot.

const HAT_COSTS: Dictionary = {"none": 0, "crown": 5, "pirate": 10}
const GLASSES_COSTS: Dictionary = {"none": 0, "shades": 5}

var _hat_node: Node3D
var _glasses_node: Node3D


func apply_cosmetics(hat_id: String, glasses_id: String) -> void:
	if _hat_node:
		_hat_node.queue_free()
		_hat_node = null
	if _glasses_node:
		_glasses_node.queue_free()
		_glasses_node = null

	if hat_id != "none":
		_hat_node = _build_hat(hat_id)
		if _hat_node:
			add_child(_hat_node)
	if glasses_id != "none":
		_glasses_node = _build_glasses(glasses_id)
		if _glasses_node:
			add_child(_glasses_node)


func _build_hat(hat_id: String) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0.0, 0.96, 0.0)
	var mesh_inst := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	if hat_id == "crown":
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.22
		cyl.bottom_radius = 0.18
		cyl.height = 0.22
		mat.albedo_color = Color(1.0, 0.82, 0.14, 1.0)
		mat.metallic = 0.6
		cyl.material = mat
		mesh_inst.mesh = cyl
	else:
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.22, 0.34)
		mat.albedo_color = Color(0.14, 0.14, 0.18, 1.0)
		box.material = mat
		mesh_inst.mesh = box
	root.add_child(mesh_inst)
	return root


func _build_glasses(glasses_id: String) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0.0, 0.78, -0.34)
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.42, 0.1, 0.06)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.07, 0.1, 1.0) if glasses_id == "shades" else Color(0.2, 0.6, 0.95, 1.0)
	mat.roughness = 0.2
	box.material = mat
	mesh_inst.mesh = box
	root.add_child(mesh_inst)
	return root
