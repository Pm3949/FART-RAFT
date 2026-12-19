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
	if hat_id == "crown":
		var gold_mat := StandardMaterial3D.new()
		gold_mat.albedo_color = Color("#FFD166")
		gold_mat.metallic = 0.55
		gold_mat.roughness = 0.28

		var band := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.21
		cyl.bottom_radius = 0.19
		cyl.height = 0.14
		cyl.material = gold_mat
		band.mesh = cyl
		root.add_child(band)

		for i: int in range(5):
			var ang: float = (float(i) / 5.0) * TAU
			var spike := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.01
			cone.bottom_radius = 0.065
			cone.height = 0.14
			cone.material = gold_mat
			spike.mesh = cone
			spike.position = Vector3(cos(ang) * 0.16, 0.11, sin(ang) * 0.16)
			root.add_child(spike)

		var gem_mat := StandardMaterial3D.new()
		gem_mat.albedo_color = Color("#FF4D6D")
		gem_mat.emission_enabled = true
		gem_mat.emission = Color("#FF4D6D")
		gem_mat.emission_energy_multiplier = 0.35
		var gem := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = 0.042
		sphere.height = 0.084
		sphere.material = gem_mat
		gem.mesh = sphere
		gem.position = Vector3(0.0, 0.01, -0.20)
		root.add_child(gem)
	else:
		var hat_mat := StandardMaterial3D.new()
		hat_mat.albedo_color = Color("#1B2236")
		hat_mat.roughness = 0.65

		var brim := MeshInstance3D.new()
		var brim_mesh := CylinderMesh.new()
		brim_mesh.top_radius = 0.36
		brim_mesh.bottom_radius = 0.38
		brim_mesh.height = 0.04
		brim_mesh.material = hat_mat
		brim.mesh = brim_mesh
		brim.position = Vector3(0.0, -0.05, 0.0)
		root.add_child(brim)

		var crown_part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.36, 0.22, 0.32)
		box.material = hat_mat
		crown_part.mesh = box
		crown_part.position = Vector3(0.0, 0.06, 0.0)
		root.add_child(crown_part)

		var trim_mat := StandardMaterial3D.new()
		trim_mat.albedo_color = Color("#FFD166")
		trim_mat.metallic = 0.45
		var emblem := MeshInstance3D.new()
		var emblem_box := BoxMesh.new()
		emblem_box.size = Vector3(0.14, 0.09, 0.04)
		emblem_box.material = trim_mat
		emblem.mesh = emblem_box
		emblem.position = Vector3(0.0, 0.07, -0.17)
		root.add_child(emblem)
	return root


func _build_glasses(glasses_id: String) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(0.0, 0.78, -0.34)
	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = Color("#17233D") if glasses_id == "shades" else Color("#19B5FE")
	frame_mat.roughness = 0.22

	var lens_mat := StandardMaterial3D.new()
	lens_mat.albedo_color = Color("#0D1526")
	lens_mat.metallic = 0.35
	lens_mat.roughness = 0.08

	var bridge := MeshInstance3D.new()
	var bridge_box := BoxMesh.new()
	bridge_box.size = Vector3(0.44, 0.032, 0.045)
	bridge_box.material = frame_mat
	bridge.mesh = bridge_box
	bridge.position = Vector3(0.0, 0.032, 0.0)
	root.add_child(bridge)

	for side: float in [-0.115, 0.115]:
		var lens := MeshInstance3D.new()
		var lens_box := BoxMesh.new()
		lens_box.size = Vector3(0.16, 0.10, 0.055)
		lens_box.material = lens_mat
		lens.mesh = lens_box
		lens.position = Vector3(side, 0.0, 0.0)
		root.add_child(lens)
	return root
