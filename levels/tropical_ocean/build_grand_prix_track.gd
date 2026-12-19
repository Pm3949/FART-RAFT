@tool
extends SceneTree
## Generates and bakes the complete 3,450m 8-section Fart Together Grand Prix track
## into res://scenes/tracks/Track01_GrandPrix.tscn + optimized mesh/collision assets.

const OUT_SCENE := "res://scenes/tracks/Track01_GrandPrix.tscn"
const ASSET_DIR := "res://levels/tropical_ocean/grand_prix_assets/"
const STEP_METERS := 6.0
const CHUNK_LEN_METERS := 440.0

var _water_shader: Shader = preload("res://assets/shaders/chute_water.gdshader")
var _cp_scene: PackedScene = preload("res://scenes/tracks/components/TrackCheckpoint.tscn")
var _finish_scene: PackedScene = preload("res://scenes/tracks/components/FinishLineGate.tscn")
var _boost_scene: PackedScene = preload("res://scenes/tracks/components/BoostZone.tscn")
var _start_scene: PackedScene = preload("res://scenes/tracks/components/StartGate.tscn")
var _bumper_scene: PackedScene = preload("res://scenes/tracks/components/chute/BouncyBumper.tscn")
var _coin_scene: PackedScene = preload("res://scenes/obstacles/CollectibleCoin.tscn")
var _rock_scene: PackedScene = preload("res://scenes/obstacles/RockObstacle.tscn")
var _barrel_scene: PackedScene = preload("res://scenes/obstacles/FloatingBarrelObstacle.tscn")


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ASSET_DIR))
	var root := Node3D.new()
	root.name = "Track01_GrandPrix"
	root.add_to_group("chute_track", true)

	var curve := _build_grand_prix_curve()
	var total_len: float = curve.get_baked_length()
	print("[GrandPrixBuilder] Baked spline length: %.1f m" % total_len)

	var samples: Array[Dictionary] = _sample_spline(curve, total_len)
	_build_road_chunks(root, samples)
	_build_shortcuts(root, samples)
	_build_bridge_and_river(root, samples)
	_build_coastal_ocean_and_beach(root, samples)
	_build_mountain_tunnel(root, samples)
	_build_environments(root, samples)
	_build_stadium_finish(root, samples)
	_build_ramps_boosts_obstacles(root, samples)
	_build_checkpoints_and_waypoints(root, samples)

	var packed := PackedScene.new()
	_set_owner_recursive(root, root)
	var pack_err: Error = packed.pack(root)
	if pack_err != OK:
		push_error("Failed to pack Grand Prix scene: %d" % pack_err)
		quit(1)
		return
	var save_err: Error = ResourceSaver.save(packed, OUT_SCENE)
	if save_err != OK:
		push_error("Failed to save %s: %d" % [OUT_SCENE, save_err])
		quit(1)
		return
	print("[GrandPrixBuilder] Successfully baked %s (%.1f m, %d samples)" % [OUT_SCENE, total_len, samples.size()])
	root.free()
	quit(0)


func _set_owner_recursive(node: Node, owner: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner
		# Do not recurse into instanced PackedScene internals
		if child.scene_file_path.is_empty():
			_set_owner_recursive(child, owner)


func _build_grand_prix_curve() -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 2.0
	# Control points carefully laid out for ~3,450m total arc length, gentle racing curves,
	# gradual elevation climbs/descents, and zero self-intersections.
	var pts: Array[Vector3] = [
		# 1. Starting Village (0 - 400m): wide straightaway into gentle right sweep
		Vector3(0.0, 0.0, 10.0),
		Vector3(0.0, 0.0, -140.0),
		Vector3(25.0, 0.0, -280.0),
		Vector3(95.0, 0.5, -395.0),
		# 2. Green Forest Road (400 - 850m): sweeping forest S-curves
		Vector3(210.0, 1.5, -470.0),
		Vector3(345.0, 2.5, -490.0),
		Vector3(470.0, 2.0, -430.0),
		Vector3(595.0, 1.5, -395.0),
		# 3. River Bridge (850 - 1250m): long straight bridge crossing at y = 3.0m
		Vector3(730.0, 3.0, -415.0),
		Vector3(885.0, 3.2, -455.0),
		Vector3(1040.0, 3.0, -495.0),
		# 4. Coastal Road (1250 - 1700m): curving southward along the bright blue coast
		Vector3(1195.0, 1.0, -525.0),
		Vector3(1330.0, 0.0, -610.0),
		Vector3(1410.0, 0.0, -750.0),
		Vector3(1420.0, 0.5, -900.0),
		# 5. Mountain Climb & Tunnel (1700 - 2150m): gradual climb to y = 18m through 220m tunnel
		Vector3(1355.0, 4.5, -1040.0),
		Vector3(1245.0, 11.0, -1145.0),
		Vector3(1105.0, 16.5, -1195.0),
		Vector3(950.0, 18.0, -1205.0),
		# 6. Mountain Descent (2150 - 2600m): smooth long downhill S-curves dropping from +18m to -4m
		Vector3(800.0, 13.0, -1185.0),
		Vector3(670.0, 6.0, -1120.0),
		Vector3(540.0, -0.5, -1060.0),
		Vector3(400.0, -4.0, -1055.0),
		# 7. Fun Park Road (2600 - 3100m): wide playful curves looping back toward stadium
		Vector3(265.0, -4.0, -1115.0),
		Vector3(145.0, -3.5, -1210.0),
		Vector3(20.0, -3.0, -1280.0),
		Vector3(-125.0, -3.0, -1280.0),
		# 8. Final Racing Stretch & Stadium (3100 - 3450m): high-speed finale straight
		Vector3(-265.0, -3.0, -1225.0),
		Vector3(-395.0, -3.0, -1145.0),
		Vector3(-525.0, -3.0, -1065.0),
	]

	for i: int in range(pts.size()):
		var p_scaled := Vector3(pts[i].x * 0.785, pts[i].y, (pts[i].z - 10.0) * 0.785 + 10.0)
		pts[i] = p_scaled
	for i: int in range(pts.size()):
		var prev_p: Vector3 = pts[maxi(i - 1, 0)]
		var next_p: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var tangent: Vector3 = (next_p - prev_p) * 0.24
		c.add_point(pts[i], -tangent, tangent)
	return c


func _sample_spline(curve: Curve3D, total_len: float) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	var count: int = int(ceil(total_len / STEP_METERS)) + 1
	for i: int in range(count):
		var s: float = minf(float(i) * STEP_METERS, total_len)
		var tf: Transform3D = curve.sample_baked_with_rotation(s, true, true)
		var pos: Vector3 = tf.origin
		var fwd: Vector3 = -tf.basis.z
		fwd = fwd.normalized()
		var flat_fwd := Vector3(fwd.x, 0.0, fwd.z).normalized()
		var right: Vector3 = flat_fwd.cross(Vector3.UP).normalized()
		var up: Vector3 = right.cross(fwd).normalized()
		var hw: float = _road_half_width(s, total_len)
		var yaw: float = atan2(-flat_fwd.x, -flat_fwd.z)
		list.append({
			"s": s,
			"pos": pos,
			"fwd": fwd,
			"flat_fwd": flat_fwd,
			"right": right,
			"up": up,
			"hw": hw,
			"yaw": yaw,
			"basis": Basis(right, up, -fwd),
		})
	return list


func _road_half_width(s: float, total_len: float) -> float:
	if s < 80.0:
		return lerpf(13.0, 9.5, s / 80.0) # 26m starting grid tapering smoothly to 19m
	if s > total_len - 320.0:
		var t: float = clampf((s - (total_len - 320.0)) / 180.0, 0.0, 1.0)
		return lerpf(9.5, 11.5, t) # 23m final stadium stretch
	if s >= 880.0 and s <= 1180.0:
		return 9.0 # 18m wide bridge
	return 9.5 # 19m wide racing road throughout


func _find_sample_at(samples: Array[Dictionary], target_s: float) -> Dictionary:
	var best: Dictionary = samples[0]
	var best_d: float = INF
	for st: Dictionary in samples:
		var d: float = absf(float(st["s"]) - target_s)
		if d < best_d:
			best_d = d
			best = st
	return best


func _make_std_mat(col: Color, rough: float = 0.75, metallic: float = 0.0, emissive: Color = Color.BLACK, emit_energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metallic
	if emit_energy > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emit_energy
	return m


func _make_water_mat(shallow: Color, deep: Color, speed: float, dir: Vector2, wave_str: float = 0.65, foam: float = 0.4) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = _water_shader
	sm.set_shader_parameter("water_color", deep)
	sm.set_shader_parameter("shallow_color", shallow)
	sm.set_shader_parameter("foam_color", Color(0.92, 0.98, 1.0, 1.0))
	sm.set_shader_parameter("flow_speed", speed)
	sm.set_shader_parameter("wave_strength", wave_str)
	sm.set_shader_parameter("foam_amount", foam)
	sm.set_shader_parameter("flow_direction", dir)
	return sm


func _build_road_chunks(root: Node3D, samples: Array[Dictionary]) -> void:
	var road_root := Node3D.new()
	road_root.name = "RoadNetwork"
	root.add_child(road_root)

	var mat_water_channel := _make_water_mat(Color(0.08, 0.68, 0.90), Color(0.015, 0.28, 0.58), 1.45, Vector2(0.0, 1.0), 0.78, 0.45)
	var mat_bank := _make_std_mat(Color(0.32, 0.68, 0.28), 0.85)
	var mat_curb_a := _make_std_mat(Color(0.92, 0.28, 0.22), 0.55)
	var mat_curb_b := _make_std_mat(Color(0.95, 0.95, 0.95), 0.55)

	var phys_road := PhysicsMaterial.new()
	phys_road.friction = 0.02
	phys_road.bounce = 0.08

	var total_len: float = float(samples[samples.size() - 1]["s"])
	var chunk_count: int = int(ceil(total_len / CHUNK_LEN_METERS))

	for c_idx: int in range(chunk_count):
		var s_start: float = float(c_idx) * CHUNK_LEN_METERS
		var s_end: float = s_start + CHUNK_LEN_METERS + STEP_METERS * 0.6
		var ring_indices: Array[int] = []
		for i: int in range(samples.size()):
			var s: float = float(samples[i]["s"])
			if s >= s_start - STEP_METERS * 1.1 and s <= s_end:
				ring_indices.append(i)
		if ring_indices.size() < 2:
			continue

		var st_water := SurfaceTool.new()
		var st_bank := SurfaceTool.new()
		var st_curb_r := SurfaceTool.new()
		var st_curb_w := SurfaceTool.new()
		var st_col_solid := SurfaceTool.new()
		var st_col_glide := SurfaceTool.new()

		for st: SurfaceTool in [st_water, st_bank, st_curb_r, st_curb_w, st_col_solid, st_col_glide]:
			st.begin(Mesh.PRIMITIVE_TRIANGLES)

		for k: int in range(ring_indices.size() - 1):
			var a: Dictionary = samples[ring_indices[k]]
			var b: Dictionary = samples[ring_indices[k + 1]]
			var pa: Vector3 = a["pos"]
			var pb: Vector3 = b["pos"]
			var ra: Vector3 = a["right"]
			var rb: Vector3 = b["right"]
			var ua: Vector3 = a["up"]
			var ub: Vector3 = b["up"]
			var hwa: float = float(a["hw"])
			var hwb: float = float(b["hw"])
			var sa: float = float(a["s"])
			var sb: float = float(b["s"])

			# Main flowing water canal [-hw, +hw] (animated UV along flow direction)
			_add_quad_uv(st_water, pa - ra * hwa, pa + ra * hwa, pb + rb * hwb, pb - rb * hwb, ua, ub, sa * 0.04, sb * 0.04)

			# Natural raised riverbanks [hw, hw+2.2] on both sides
			var sh_w := 2.2
			var sh_h := 0.22
			_add_quad_uv(st_bank, pa - ra * (hwa + sh_w) + ua * sh_h, pa - ra * hwa, pb - rb * hwb, pb - rb * (hwb + sh_w) + ub * sh_h, ua, ub, sa * 0.05, sb * 0.05)
			_add_quad_uv(st_bank, pa + ra * hwa, pa + ra * (hwa + sh_w) + ua * sh_h, pb + rb * (hwb + sh_w) + ub * sh_h, pb + rb * hwb, ua, ub, sa * 0.05, sb * 0.05)

			# Alternating red/white racing boundary buoys/curbs (skip outer edge where water shortcuts open!)
			var curb_st: SurfaceTool = st_curb_r if (k % 2 == 0) else st_curb_w
			var open_right_sc1: bool = (sa >= 635.0 and sa <= 785.0)
			var open_left_sc2: bool = (sa >= 1720.0 and sa <= 1820.0)
			if not open_left_sc2:
				_add_quad_uv(curb_st, pa - ra * (hwa + sh_w + 0.9) + ua * 1.45, pa - ra * (hwa + sh_w) + ua * sh_h, pb - rb * (hwb + sh_w) + ub * sh_h, pb - rb * (hwb + sh_w + 0.9) + ub * 1.45, ua, ub, 0.0, 1.0)
			if not open_right_sc1:
				_add_quad_uv(curb_st, pa + ra * (hwa + sh_w) + ua * sh_h, pa + ra * (hwa + sh_w + 0.9) + ua * 1.45, pb + rb * (hwb + sh_w + 0.9) + ub * 1.45, pb + rb * (hwb + sh_w) + ub * sh_h, ua, ub, 0.0, 1.0)

			# Layer 4 Water buoyancy surface right at visual water level
			_add_quad_uv(st_col_glide, pa - ra * (hwa + 1.8), pa + ra * (hwa + 1.8), pb + rb * (hwb + 1.8), pb - rb * (hwb + 1.8), ua, ub, 0.0, 1.0)

			# Layer 1 Solid canal bed (-0.28m below water) + raised side boundary walls
			var fa: Vector3 = pa - ua * 0.28
			var fb: Vector3 = pb - ub * 0.28
			_add_quad_uv(st_col_solid, fa - ra * (hwa + sh_w), fa + ra * (hwa + sh_w), fb + rb * (hwb + sh_w), fb - rb * (hwb + sh_w), ua, ub, 0.0, 1.0)
			if not open_left_sc2:
				_add_quad_uv(st_col_solid, fa - ra * (hwa + sh_w), fb - rb * (hwb + sh_w), fb - rb * (hwb + sh_w) + ub * 3.2, fa - ra * (hwa + sh_w) + ua * 3.2, ra, rb, 0.0, 1.0)
			if not open_right_sc1:
				_add_quad_uv(st_col_solid, fa + ra * (hwa + sh_w) + ua * 3.2, fb + rb * (hwb + sh_w) + ub * 3.2, fb + rb * (hwb + sh_w), fa + ra * (hwa + sh_w), -ra, -rb, 0.0, 1.0)

		var mesh := ArrayMesh.new()
		for entry: Array in [
			[st_water, mat_water_channel],
			[st_bank, mat_bank],
			[st_curb_r, mat_curb_a],
			[st_curb_w, mat_curb_b],
		]:
			var st_part: SurfaceTool = entry[0]
			st_part.generate_normals()
			var arrays: Array = st_part.commit_to_arrays()
			if arrays.size() > 0 and arrays[Mesh.ARRAY_VERTEX] != null and (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() > 0:
				var surf_idx: int = mesh.get_surface_count()
				mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
				mesh.surface_set_material(surf_idx, entry[1])

		var mesh_path: String = "%sroad_chunk_%d.res" % [ASSET_DIR, c_idx]
		ResourceSaver.save(mesh, mesh_path)

		var mi := MeshInstance3D.new()
		mi.name = "RoadChunk%d" % c_idx
		mi.mesh = load(mesh_path)
		mi.visibility_range_end = 720.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		road_root.add_child(mi)

		# Solid safety collision (Layer 1)
		st_col_solid.generate_normals()
		var col_mesh: ArrayMesh = st_col_solid.commit()
		var shape_solid := col_mesh.create_trimesh_shape()
		shape_solid.backface_collision = true
		var sb_solid := StaticBody3D.new()
		sb_solid.name = "RoadSolidCol%d" % c_idx
		sb_solid.collision_layer = 1
		sb_solid.collision_mask = 0
		sb_solid.physics_material_override = phys_road
		var cs_solid := CollisionShape3D.new()
		cs_solid.shape = shape_solid
		sb_solid.add_child(cs_solid)
		road_root.add_child(sb_solid)

		# Buoyancy guide collision (Layer 4 / mask 8)
		st_col_glide.generate_normals()
		var glide_mesh: ArrayMesh = st_col_glide.commit()
		var shape_glide := glide_mesh.create_trimesh_shape()
		var sb_glide := StaticBody3D.new()
		sb_glide.name = "ChuteWater%d" % c_idx
		sb_glide.collision_layer = 8
		sb_glide.collision_mask = 0
		var cs_glide := CollisionShape3D.new()
		cs_glide.shape = shape_glide
		sb_glide.add_child(cs_glide)
		road_root.add_child(sb_glide)


func _add_quad_uv(st: SurfaceTool, v0: Vector3, v1: Vector3, v2: Vector3, v3: Vector3, n0: Vector3, n1: Vector3, v_a: float, v_b: float) -> void:
	# Clockwise front-face winding (matching Godot PlaneMesh)
	st.set_normal(n0); st.set_uv(Vector2(0.0, v_a)); st.add_vertex(v0)
	st.set_normal(n1); st.set_uv(Vector2(1.0, v_b)); st.add_vertex(v2)
	st.set_normal(n0); st.set_uv(Vector2(1.0, v_a)); st.add_vertex(v1)
	# Triangle 2: v0, v3, v2
	st.set_normal(n0); st.set_uv(Vector2(0.0, v_a)); st.add_vertex(v0)
	st.set_normal(n1); st.set_uv(Vector2(0.0, v_b)); st.add_vertex(v3)
	st.set_normal(n1); st.set_uv(Vector2(1.0, v_b)); st.add_vertex(v2)


func _build_shortcuts(root: Node3D, samples: Array[Dictionary]) -> void:
	var sc_root := Node3D.new()
	sc_root.name = "Shortcuts"
	root.add_child(sc_root)

	var sc_mat := _make_water_mat(Color(0.12, 0.74, 0.94), Color(0.02, 0.32, 0.64), 1.65, Vector2(0.0, 1.0), 0.75, 0.5)
	var phys_sc := PhysicsMaterial.new()
	phys_sc.friction = 0.02

	# Shortcut 1: Forest Inner Cut (645m -> 780m, shifted +14m right along chord)
	_build_shortcut_ribbon(sc_root, "ForestShortcut", samples, 645.0, 780.0, 13.0, 9.5, sc_mat, phys_sc)
	# Shortcut 2: Mountain Ledge Cut (1725m -> 1815m, shifted -13m left before tunnel)
	_build_shortcut_ribbon(sc_root, "MountainShortcut", samples, 1725.0, 1815.0, -12.5, 9.5, sc_mat, phys_sc)


func _build_shortcut_ribbon(parent: Node3D, s_name: String, samples: Array[Dictionary], s0: float, s1: float, peak_lat: float, width: float, mat: Material, phys: PhysicsMaterial) -> void:
	var pts: Array[Dictionary] = []
	for st: Dictionary in samples:
		var s: float = float(st["s"])
		if s >= s0 and s <= s1:
			var t: float = (s - s0) / maxf(s1 - s0, 1.0)
			var lat: float = sin(t * PI) * peak_lat
			var p: Vector3 = (st["pos"] as Vector3) + (st["right"] as Vector3) * lat
			pts.append({"pos": p, "right": st["right"], "up": st["up"], "s": s})
	if pts.size() < 2:
		return

	var st_vis := SurfaceTool.new()
	var st_col := SurfaceTool.new()
	var st_glide := SurfaceTool.new()
	st_vis.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_col.begin(Mesh.PRIMITIVE_TRIANGLES)
	st_glide.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw: float = width * 0.5
	for i: int in range(pts.size() - 1):
		var a: Dictionary = pts[i]
		var b: Dictionary = pts[i + 1]
		var pa: Vector3 = a["pos"]
		var pb: Vector3 = b["pos"]
		var ra: Vector3 = a["right"]
		var rb: Vector3 = b["right"]
		var ua: Vector3 = a["up"]
		var ub: Vector3 = b["up"]
		_add_quad_uv(st_vis, pa - ra * hw, pa + ra * hw, pb + rb * hw, pb - rb * hw, ua, ub, float(a["s"]) * 0.04, float(b["s"]) * 0.04)
		_add_quad_uv(st_glide, pa - ra * hw, pa + ra * hw, pb + rb * hw, pb - rb * hw, ua, ub, 0.0, 1.0)
		_add_quad_uv(st_col, pa - ra * hw - ua * 0.28, pa + ra * hw - ua * 0.28, pb + rb * hw - ub * 0.28, pb - rb * hw - ub * 0.28, ua, ub, 0.0, 1.0)

	st_vis.generate_normals()
	var mesh := st_vis.commit()
	mesh.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.name = s_name + "Mesh"
	mi.mesh = mesh
	mi.visibility_range_end = 550.0
	parent.add_child(mi)

	st_col.generate_normals()
	var sb := StaticBody3D.new()
	sb.name = s_name + "Solid"
	sb.collision_layer = 1
	sb.collision_mask = 0
	sb.physics_material_override = phys
	var cs := CollisionShape3D.new()
	cs.shape = st_col.commit().create_trimesh_shape()
	sb.add_child(cs)
	parent.add_child(sb)

	st_glide.generate_normals()
	var sb_g := StaticBody3D.new()
	sb_g.name = s_name + "Glide"
	sb_g.collision_layer = 8
	sb_g.collision_mask = 0
	var cs_g := CollisionShape3D.new()
	cs_g.shape = st_glide.commit().create_trimesh_shape()
	sb_g.add_child(cs_g)
	parent.add_child(sb_g)


func _build_bridge_and_river(root: Node3D, samples: Array[Dictionary]) -> void:
	var env := Node3D.new()
	env.name = "RiverAndBridge"
	root.add_child(env)

	# Separate flowing river water surface below the bridge (no road collision!)
	var river_center: Dictionary = _find_sample_at(samples, 1050.0)
	var rpos: Vector3 = river_center["pos"]
	var r_plane := PlaneMesh.new()
	r_plane.size = Vector2(95.0, 380.0)
	r_plane.subdivide_width = 24
	r_plane.subdivide_depth = 64

	var river_mi := MeshInstance3D.new()
	river_mi.name = "FlowingRiverWater"
	river_mi.mesh = r_plane
	river_mi.material_override = _make_water_mat(Color(0.12, 0.72, 0.90), Color(0.03, 0.34, 0.64), 1.6, Vector2(0.0, -1.0), 0.75, 0.5)
	river_mi.transform = Transform3D(Basis(Vector3.UP, float(river_center["yaw"]) + PI * 0.5), rpos + Vector3(0.0, -9.0, 0.0))
	river_mi.visibility_range_end = 700.0
	env.add_child(river_mi)

	# Bridge structural side rails and piers (920m -> 1180m)
	var bridge_wood := _make_std_mat(Color(0.58, 0.36, 0.20), 0.78)
	var pier_stone := _make_std_mat(Color(0.55, 0.56, 0.60), 0.85)
	var rail_box := BoxMesh.new()
	rail_box.size = Vector3(0.8, 1.8, 13.0)
	rail_box.material = bridge_wood
	var pier_box := BoxMesh.new()
	pier_box.size = Vector3(2.4, 16.0, 2.4)
	pier_box.material = pier_stone

	var rail_pts: Array[Transform3D] = []
	var pier_pts: Array[Transform3D] = []
	for st: Dictionary in samples:
		var s: float = float(st["s"])
		if s >= 920.0 and s <= 1180.0:
			var idx: int = int(s / STEP_METERS)
			var hw: float = float(st["hw"])
			var p: Vector3 = st["pos"]
			var r: Vector3 = st["right"]
			var b: Basis = st["basis"]
			if idx % 2 == 0:
				rail_pts.append(Transform3D(b, p - r * (hw + 1.1) + Vector3(0, 1.0, 0)))
				rail_pts.append(Transform3D(b, p + r * (hw + 1.1) + Vector3(0, 1.0, 0)))
			if idx % 5 == 0:
				pier_pts.append(Transform3D(b, p - r * (hw + 0.5) + Vector3(0, -8.5, 0)))
				pier_pts.append(Transform3D(b, p + r * (hw + 0.5) + Vector3(0, -8.5, 0)))

	_add_multimesh(env, "BridgeRailsMM", rail_box, rail_pts, 600.0)
	_add_multimesh(env, "BridgePiersMM", pier_box, pier_pts, 650.0)


func _build_coastal_ocean_and_beach(root: Node3D, samples: Array[Dictionary]) -> void:
	var coast := Node3D.new()
	coast.name = "CoastalEnvironment"
	root.add_child(coast)

	var mid: Dictionary = _find_sample_at(samples, 1480.0)
	var cpos: Vector3 = mid["pos"]

	# Expansive separate flowing coastal ocean (no collision, animated UV waves)
	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(520.0, 620.0)
	ocean_plane.subdivide_width = 48
	ocean_plane.subdivide_depth = 48

	var ocean_mi := MeshInstance3D.new()
	ocean_mi.name = "CoastalOceanWater"
	ocean_mi.mesh = ocean_plane
	ocean_mi.material_override = _make_water_mat(Color(0.14, 0.78, 0.92), Color(0.02, 0.34, 0.66), 0.75, Vector2(-0.6, -0.8), 0.85, 0.45)
	ocean_mi.transform = Transform3D(Basis.IDENTITY, cpos + Vector3(240.0, -3.2, -30.0))
	ocean_mi.visibility_range_end = 900.0
	coast.add_child(ocean_mi)

	# Golden sandy beach strip alongside the coastal road (1250m -> 1700m)
	var sand_mat := _make_std_mat(Color(0.96, 0.86, 0.56), 0.88)
	var st_sand := SurfaceTool.new()
	st_sand.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c_samples: Array[Dictionary] = []
	for st: Dictionary in samples:
		var s: float = float(st["s"])
		if s >= 1230.0 and s <= 1710.0:
			c_samples.append(st)
	for i: int in range(c_samples.size() - 1):
		var a: Dictionary = c_samples[i]
		var b: Dictionary = c_samples[i + 1]
		var pa: Vector3 = a["pos"]
		var pb: Vector3 = b["pos"]
		var ra: Vector3 = a["right"]
		var rb: Vector3 = b["right"]
		var hwa: float = float(a["hw"]) + 2.2
		var hwb: float = float(b["hw"]) + 2.2
		# Beach slopes from right/ocean side (+ra, East outside loop) into ocean
		var inner_a: Vector3 = pa + ra * hwa + Vector3(0, -0.3, 0)
		var outer_a: Vector3 = pa + ra * (hwa + 42.0) + Vector3(0, -4.2, 0)
		var inner_b: Vector3 = pb + rb * hwb + Vector3(0, -0.3, 0)
		var outer_b: Vector3 = pb + rb * (hwb + 42.0) + Vector3(0, -4.2, 0)
		_add_quad_uv(st_sand, inner_a, outer_a, outer_b, inner_b, Vector3.UP, Vector3.UP, 0.0, 1.0)
	st_sand.generate_normals()
	var sand_mesh := st_sand.commit()
	sand_mesh.surface_set_material(0, sand_mat)
	var sand_mi := MeshInstance3D.new()
	sand_mi.name = "CoastalBeach"
	sand_mi.mesh = sand_mesh
	sand_mi.visibility_range_end = 700.0
	coast.add_child(sand_mi)

	# Palm trees along Coastal Road (MultiMesh)
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.25
	trunk_mesh.bottom_radius = 0.45
	trunk_mesh.height = 7.0
	trunk_mesh.radial_segments = 7
	trunk_mesh.material = _make_std_mat(Color(0.54, 0.36, 0.20), 0.85)

	var palm_crown := SphereMesh.new()
	palm_crown.radius = 2.8
	palm_crown.height = 1.8
	palm_crown.radial_segments = 8
	palm_crown.rings = 4
	palm_crown.material = _make_std_mat(Color(0.22, 0.74, 0.30), 0.78)

	var trunk_tfs: Array[Transform3D] = []
	var crown_tfs: Array[Transform3D] = []
	for i: int in range(c_samples.size()):
		if i % 3 != 0:
			continue
		var st: Dictionary = c_samples[i]
		var p: Vector3 = st["pos"]
		var r: Vector3 = st["right"]
		var lat: float = float(st["hw"]) + 9.0 + float((i % 2) * 6)
		var base_p: Vector3 = p + r * lat + Vector3(0, -1.2, 0)
		var tilt := Basis(Vector3.FORWARD, 0.18 if (i % 2 == 0) else -0.18)
		trunk_tfs.append(Transform3D(tilt, base_p + Vector3(0, 3.2, 0)))
		crown_tfs.append(Transform3D(Basis.IDENTITY, base_p + Vector3(0, 6.8, 0)))

	_add_multimesh(coast, "PalmTrunksMM", trunk_mesh, trunk_tfs, 600.0)
	_add_multimesh(coast, "PalmCrownsMM", palm_crown, crown_tfs, 600.0)


func _build_mountain_tunnel(root: Node3D, samples: Array[Dictionary]) -> void:
	var m_root := Node3D.new()
	m_root.name = "MountainTunnel"
	root.add_child(m_root)

	# Spacious 16m-tall, 24m-wide vaulted tunnel (1820m -> 2040m) so chase camera stays cleanly inside!
	var rock_mat := _make_std_mat(Color(0.34, 0.35, 0.40), 0.88)
	var strip_mat := _make_std_mat(Color(1.0, 0.78, 0.25), 0.3, 0.0, Color(1.0, 0.75, 0.2), 1.4)

	var wall_l_mesh := BoxMesh.new()
	wall_l_mesh.size = Vector3(2.5, 16.0, 12.5)
	wall_l_mesh.material = rock_mat
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(28.0, 3.0, 12.5)
	roof_mesh.material = rock_mat
	var light_strip := BoxMesh.new()
	light_strip.size = Vector3(0.45, 0.35, 8.0)
	light_strip.material = strip_mat

	var wall_tfs: Array[Transform3D] = []
	var roof_tfs: Array[Transform3D] = []
	var strip_tfs: Array[Transform3D] = []

	for st: Dictionary in samples:
		var s: float = float(st["s"])
		if s >= 1820.0 and s <= 2040.0:
			var idx: int = int(s / STEP_METERS)
			if idx % 2 != 0:
				continue
			var p: Vector3 = st["pos"]
			var r: Vector3 = st["right"]
			var u: Vector3 = st["up"]
			var b: Basis = st["basis"]
			var hw: float = float(st["hw"]) + 2.6
			wall_tfs.append(Transform3D(b, p - r * hw + u * 7.5))
			wall_tfs.append(Transform3D(b, p + r * hw + u * 7.5))
			roof_tfs.append(Transform3D(b, p + u * 16.5))
			strip_tfs.append(Transform3D(b, p - r * (hw - 1.5) + u * 5.0))
			strip_tfs.append(Transform3D(b, p + r * (hw - 1.5) + u * 5.0))

	_add_multimesh(m_root, "TunnelWallsMM", wall_l_mesh, wall_tfs, 650.0)
	_add_multimesh(m_root, "TunnelRoofMM", roof_mesh, roof_tfs, 650.0)
	_add_multimesh(m_root, "TunnelGuideLightsMM", light_strip, strip_tfs, 550.0)


func _build_environments(root: Node3D, samples: Array[Dictionary]) -> void:
	var env := Node3D.new()
	env.name = "SceneryEnvironments"
	root.add_child(env)

	# Reusable low-poly stylized shapes instanced via MultiMesh (ultra mobile friendly)
	var house_body := BoxMesh.new()
	house_body.size = Vector3(7.0, 5.5, 7.0)
	house_body.material = _make_std_mat(Color(0.95, 0.88, 0.72), 0.8)

	var house_roof := CylinderMesh.new()
	house_roof.top_radius = 0.2
	house_roof.bottom_radius = 5.6
	house_roof.height = 3.8
	house_roof.radial_segments = 4
	house_roof.material = _make_std_mat(Color(0.88, 0.28, 0.22), 0.68)

	var pine_trunk := CylinderMesh.new()
	pine_trunk.top_radius = 0.35
	pine_trunk.bottom_radius = 0.55
	pine_trunk.height = 4.2
	pine_trunk.radial_segments = 6
	pine_trunk.material = _make_std_mat(Color(0.46, 0.29, 0.16), 0.9)

	var pine_crown := CylinderMesh.new()
	pine_crown.top_radius = 0.1
	pine_crown.bottom_radius = 3.2
	pine_crown.height = 7.5
	pine_crown.radial_segments = 7
	pine_crown.material = _make_std_mat(Color(0.18, 0.62, 0.24), 0.82)

	var rock_mtn := SphereMesh.new()
	rock_mtn.radius = 22.0
	rock_mtn.height = 34.0
	rock_mtn.radial_segments = 7
	rock_mtn.rings = 4
	rock_mtn.material = _make_std_mat(Color(0.48, 0.45, 0.48), 0.92)

	var valley_ground := BoxMesh.new()
	valley_ground.size = Vector3(48.0, 2.0, 26.0)
	valley_ground.material = _make_std_mat(Color(0.32, 0.74, 0.30), 0.88)

	var park_pillar := CylinderMesh.new()
	park_pillar.top_radius = 0.45
	park_pillar.bottom_radius = 0.55
	park_pillar.height = 11.0
	park_pillar.radial_segments = 8
	park_pillar.material = _make_std_mat(Color(0.95, 0.32, 0.68), 0.45)

	var park_top := SphereMesh.new()
	park_top.radius = 2.4
	park_top.height = 4.8
	park_top.radial_segments = 10
	park_top.rings = 6
	park_top.material = _make_std_mat(Color(1.0, 0.84, 0.18), 0.3, 0.0, Color(1.0, 0.78, 0.15), 0.7)

	var house_tfs: Array[Transform3D] = []
	var roof_tfs: Array[Transform3D] = []
	var tree_trunks: Array[Transform3D] = []
	var tree_crowns: Array[Transform3D] = []
	var mtn_tfs: Array[Transform3D] = []
	var ground_tfs: Array[Transform3D] = []
	var park_pil_tfs: Array[Transform3D] = []
	var park_top_tfs: Array[Transform3D] = []

	for i: int in range(samples.size()):
		var st: Dictionary = samples[i]
		var s: float = float(st["s"])
		var p: Vector3 = st["pos"]
		var r: Vector3 = st["right"]
		var hw: float = float(st["hw"])

		# Grass terrain pads flanking non-bridge/non-tunnel road sections
		if i % 4 == 0 and not (s >= 910.0 and s <= 1190.0) and not (s >= 1820.0 and s <= 2040.0):
			ground_tfs.append(Transform3D(Basis(Vector3.UP, float(st["yaw"])), p - r * (hw + 25.0) + Vector3(0, -1.6, 0)))
			if not (s >= 1250.0 and s <= 1700.0):
				ground_tfs.append(Transform3D(Basis(Vector3.UP, float(st["yaw"])), p + r * (hw + 25.0) + Vector3(0, -1.6, 0)))

		# 1. Starting Village (0 - 400m)
		if s < 400.0 and i % 4 == 2:
			for side: float in [-1.0, 1.0]:
				var hp: Vector3 = p + r * (side * (hw + 14.0))
				house_tfs.append(Transform3D(Basis(Vector3.UP, float(st["yaw"]) + (0.4 if side > 0 else -0.4)), hp + Vector3(0, 2.5, 0)))
				roof_tfs.append(Transform3D(Basis(Vector3.UP, PI * 0.25 + float(st["yaw"])), hp + Vector3(0, 7.1, 0)))

		# 2. Green Forest Road (400 - 850m) + 1. Village outer trees
		if ((s >= 400.0 and s < 860.0) or (s >= 50.0 and s < 400.0 and i % 3 == 0)):
			for side: float in [-1.0, 1.0]:
				if s >= 635.0 and s <= 785.0 and side > 0.0:
					continue # keep Forest Shortcut open!
				var offset: float = hw + 7.5 + float((i % 3) * 5)
				var tp: Vector3 = p + r * (side * offset)
				var sc: float = 0.85 + float(i % 4) * 0.2
				tree_trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), tp + Vector3(0, 1.6 * sc, 0)))
				tree_crowns.append(Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), tp + Vector3(0, 6.2 * sc, 0)))

		# 5 & 6. Mountains & Valley Cliffs (1700 - 2600m)
		if s >= 1680.0 and s <= 2580.0 and i % 6 == 0:
			for side: float in [-1.0, 1.0]:
				var mp: Vector3 = p + r * (side * (hw + 28.0)) + Vector3(0, 8.0 if s < 2150.0 else -6.0, 0)
				var ms: float = 0.9 + float(i % 3) * 0.35
				mtn_tfs.append(Transform3D(Basis.IDENTITY.scaled(Vector3(ms, ms * 1.2, ms)), mp))

		# 7. Fun Park Road (2600 - 3100m)
		if s >= 2600.0 and s <= 3100.0 and i % 5 == 0:
			for side: float in [-1.0, 1.0]:
				var pp: Vector3 = p + r * (side * (hw + 5.5))
				park_pil_tfs.append(Transform3D(Basis.IDENTITY, pp + Vector3(0, 5.2, 0)))
				park_top_tfs.append(Transform3D(Basis.IDENTITY, pp + Vector3(0, 11.4, 0)))

	_add_multimesh(env, "TerrainStripsMM", valley_ground, ground_tfs, 700.0)
	_add_multimesh(env, "VillageHousesMM", house_body, house_tfs, 600.0)
	_add_multimesh(env, "VillageRoofsMM", house_roof, roof_tfs, 600.0)
	_add_multimesh(env, "ForestTrunksMM", pine_trunk, tree_trunks, 600.0)
	_add_multimesh(env, "ForestCrownsMM", pine_crown, tree_crowns, 600.0)
	_add_multimesh(env, "MountainPeaksMM", rock_mtn, mtn_tfs, 950.0)
	_add_multimesh(env, "FunParkTowersMM", park_pillar, park_pil_tfs, 600.0)
	_add_multimesh(env, "FunParkOrbsMM", park_top, park_top_tfs, 600.0)


func _build_stadium_finish(root: Node3D, samples: Array[Dictionary]) -> void:
	var stad := Node3D.new()
	stad.name = "FinishStadium"
	root.add_child(stad)

	var stand_mat := _make_std_mat(Color(0.26, 0.30, 0.42), 0.75)
	var flag_mat := _make_std_mat(Color(1.0, 0.25, 0.35), 0.4, 0.0, Color(0.95, 0.25, 0.35), 0.4)
	var spec_mat := _make_std_mat(Color(0.96, 0.80, 0.22), 0.65)

	var stand_box := BoxMesh.new()
	stand_box.size = Vector3(12.0, 9.0, 28.0)
	stand_box.material = stand_mat
	var spec_box := SphereMesh.new()
	spec_box.radius = 0.65
	spec_box.height = 1.6
	spec_box.radial_segments = 6
	spec_box.rings = 4
	spec_box.material = spec_mat
	var flag_box := BoxMesh.new()
	flag_box.size = Vector3(0.4, 2.2, 3.6)
	flag_box.material = flag_mat

	var stand_tfs: Array[Transform3D] = []
	var spec_tfs: Array[Transform3D] = []
	var flag_tfs: Array[Transform3D] = []

	var total_len: float = float(samples[samples.size() - 1]["s"])
	for st: Dictionary in samples:
		var s: float = float(st["s"])
		if s >= total_len - 180.0:
			var idx: int = int(s / STEP_METERS)
			var p: Vector3 = st["pos"]
			var r: Vector3 = st["right"]
			var b: Basis = st["basis"]
			var hw: float = float(st["hw"])
			if idx % 5 == 0:
				for side: float in [-1.0, 1.0]:
					stand_tfs.append(Transform3D(b, p + r * (side * (hw + 9.5)) + Vector3(0, 4.0, 0)))
					flag_tfs.append(Transform3D(b, p + r * (side * (hw + 4.5)) + Vector3(0, 10.5, 0)))
			if idx % 2 == 0:
				for side: float in [-1.0, 1.0]:
					for tier: int in range(3):
						spec_tfs.append(Transform3D(b, p + r * (side * (hw + 5.5 + float(tier) * 2.5)) + Vector3(0, 2.5 + float(tier) * 2.2, 0)))

	_add_multimesh(stad, "GrandstandsMM", stand_box, stand_tfs, 750.0)
	_add_multimesh(stad, "SpectatorsMM", spec_box, spec_tfs, 500.0)
	_add_multimesh(stad, "StadiumFlagsMM", flag_box, flag_tfs, 700.0)

	# Finish Gate & Celebration Particles
	var fin_st: Dictionary = _find_sample_at(samples, total_len - 20.0)
	var gate := _finish_scene.instantiate() as Node3D
	gate.transform = Transform3D(Basis(Vector3.UP, float(fin_st["yaw"])), fin_st["pos"])
	gate.scale = Vector3(1.6, 1.2, 1.0) # spans entire 23m finish avenue!
	stad.add_child(gate)

	var p_mat := ParticleProcessMaterial.new()
	p_mat.direction = Vector3(0, 1, 0)
	p_mat.spread = 55.0
	p_mat.initial_velocity_min = 8.0
	p_mat.initial_velocity_max = 16.0
	p_mat.gravity = Vector3(0, -6.0, 0)
	p_mat.scale_min = 0.45
	p_mat.scale_max = 0.9
	p_mat.color = Color(1.0, 0.85, 0.2, 1.0)
	var p_mesh := SphereMesh.new()
	p_mesh.radius = 0.4
	p_mesh.height = 0.8
	var gp := GPUParticles3D.new()
	gp.name = "VictoryFireworks"
	gp.amount = 48
	gp.lifetime = 1.6
	gp.process_material = p_mat
	gp.draw_pass_1 = p_mesh
	gp.transform = Transform3D(Basis.IDENTITY, (fin_st["pos"] as Vector3) + Vector3(0, 4.0, 0))
	stad.add_child(gp)


func _build_ramps_boosts_obstacles(root: Node3D, samples: Array[Dictionary]) -> void:
	var gameplay := Node3D.new()
	gameplay.name = "TrackFeatures"
	root.add_child(gameplay)

	# Start Gate Banner near 18m
	var s0: Dictionary = _find_sample_at(samples, 18.0)
	var sg := _start_scene.instantiate() as Node3D
	sg.transform = Transform3D(Basis(Vector3.UP, float(s0["yaw"])), s0["pos"])
	sg.scale = Vector3(1.85, 1.2, 1.0)
	gameplay.add_child(sg)

	# Exactly 3 Small Ramps (8m wide on 19m road, leaving plenty of room around each ramp)
	var ramp_mat := _make_std_mat(Color(0.96, 0.52, 0.16), 0.5)
	var phys_ramp := PhysicsMaterial.new()
	phys_ramp.friction = 0.02
	for r_entry: Array in [[580.0, -3.5], [1580.0, 3.5], [2880.0, 0.0]]:
		_add_small_ramp(gameplay, samples, float(r_entry[0]), float(r_entry[1]), ramp_mat, phys_ramp)

	# Exactly 2 Speed Boost Pads (River Bridge + Fun Park Road)
	for b_s: float in [960.0, 2740.0]:
		var st: Dictionary = _find_sample_at(samples, b_s)
		var bz := _boost_scene.instantiate() as BoostZone
		bz.boost_impulse = 420.0
		bz.transform = Transform3D(Basis(Vector3.UP, float(st["yaw"])), (st["pos"] as Vector3) + Vector3(0, 0.15, 0))
		bz.scale = Vector3(1.5, 1.0, 1.5)
		gameplay.add_child(bz)

	# Exactly 3 Simple, Non-Blocking Obstacles (always leaving >12m unobstructed road)
	# 1. Coastal Road side rock pair (1460m)
	var st_obs1: Dictionary = _find_sample_at(samples, 1460.0)
	var r1 := _rock_scene.instantiate() as Node3D
	r1.transform = Transform3D(Basis.IDENTITY, (st_obs1["pos"] as Vector3) - (st_obs1["right"] as Vector3) * 6.5)
	gameplay.add_child(r1)

	# 2. Mountain Descent side barrel pair (2380m)
	var st_obs2: Dictionary = _find_sample_at(samples, 2380.0)
	var b1 := _barrel_scene.instantiate() as Node3D
	b1.transform = Transform3D(Basis.IDENTITY, (st_obs2["pos"] as Vector3) + (st_obs2["right"] as Vector3) * 6.2)
	gameplay.add_child(b1)

	# 3. Fun Park playful side bumper posts (2980m)
	var st_obs3: Dictionary = _find_sample_at(samples, 2980.0)
	for side: float in [-7.2, 7.2]:
		var bmp := _bumper_scene.instantiate() as Node3D
		bmp.transform = Transform3D(Basis.IDENTITY, (st_obs3["pos"] as Vector3) + (st_obs3["right"] as Vector3) * side)
		gameplay.add_child(bmp)

	# Guiding Collectible Coins along racing lines
	for c_s: float in [120.0, 320.0, 580.0, 710.0, 1020.0, 1400.0, 1580.0, 1920.0, 2300.0, 2740.0, 2880.0, 3250.0]:
		var cst: Dictionary = _find_sample_at(samples, c_s)
		var coin := _coin_scene.instantiate() as Node3D
		coin.transform = Transform3D(Basis.IDENTITY, (cst["pos"] as Vector3) + Vector3(0, 1.0, 0))
		gameplay.add_child(coin)


func _add_small_ramp(parent: Node3D, samples: Array[Dictionary], s_pos: float, lat: float, mat: Material, phys: PhysicsMaterial) -> void:
	var st: Dictionary = _find_sample_at(samples, s_pos)
	var p: Vector3 = (st["pos"] as Vector3) + (st["right"] as Vector3) * lat
	var yaw: float = float(st["yaw"])

	var ramp_body := StaticBody3D.new()
	ramp_body.name = "Ramp_%d" % int(s_pos)
	ramp_body.collision_layer = 9 # Layer 1 + Layer 4 so raft launches cleanly off ramp!
	ramp_body.collision_mask = 0
	ramp_body.physics_material_override = phys
	# Tilt 11 deg upward along -Z
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(11.0))
	ramp_body.transform = Transform3D(Basis(Vector3.UP, yaw) * tilt, p + Vector3(0, 0.45, 0))

	var bm := BoxMesh.new()
	bm.size = Vector3(7.5, 0.6, 10.0)
	bm.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	ramp_body.add_child(mi)

	var bs := BoxShape3D.new()
	bs.size = Vector3(7.5, 0.6, 10.0)
	var cs := CollisionShape3D.new()
	cs.shape = bs
	ramp_body.add_child(cs)
	parent.add_child(ramp_body)


func _build_checkpoints_and_waypoints(root: Node3D, samples: Array[Dictionary]) -> void:
	var cp_root := Node3D.new()
	cp_root.name = "Checkpoints"
	root.add_child(cp_root)

	# 7 Checkpoints spaced ~430m apart (0m -> 430 -> 860 -> 1290 -> 1715 -> 2155 -> 2615 -> 3080 -> 3435m Finish)
	var cp_distances: Array[float] = [430.0, 860.0, 1290.0, 1715.0, 2155.0, 2615.0, 3080.0]
	for idx: int in range(cp_distances.size()):
		var st: Dictionary = _find_sample_at(samples, cp_distances[idx])
		var cp := _cp_scene.instantiate() as TrackCheckpoint
		cp.checkpoint_index = idx + 1
		cp.override_respawn_yaw = true
		cp.respawn_yaw = float(st["yaw"])
		cp.transform = Transform3D(Basis(Vector3.UP, float(st["yaw"])), st["pos"])
		cp.scale = Vector3(1.5, 1.1, 1.0) # covers entire 20m road width!
		cp_root.add_child(cp)

	var wp_root := Node3D.new()
	wp_root.name = "Waypoints"
	root.add_child(wp_root)
	for i: int in range(0, samples.size(), 3): # every 18m
		var wp := Node3D.new()
		wp.name = "WP%d" % i
		wp.transform = Transform3D(Basis.IDENTITY, samples[i]["pos"])
		wp_root.add_child(wp)


func _add_multimesh(parent: Node3D, node_name: String, mesh: Mesh, transforms: Array[Transform3D], vis_end: float) -> void:
	if transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.instance_count = transforms.size()
	mm.mesh = mesh
	for i: int in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mm_path: String = "%s%s.res" % [ASSET_DIR, node_name]
	ResourceSaver.save(mm, mm_path)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = load(mm_path)
	mmi.visibility_range_end = vis_end
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mmi)
