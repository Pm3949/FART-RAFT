class_name PreviewThumbnailBaker
extends Node
## Renders clean studio 3D thumbnails for characters, rafts, and cosmetics once and caches them.

const THUMB_SIZE := Vector2i(280, 280)
const TRACK_THUMB_SIZE := Vector2i(384, 216)
const FINAL_SIZE := 160
const GLB_PLUS_Z_CHARS: PackedStringArray = ["monkey", "panda", "red_panda"]

const TRACK_SKY_COLORS: Dictionary = {
	"track_01_tropical_waterfall_adventure": Color(0.56, 0.87, 0.99),
	"track_02_canyon_rush": Color(0.98, 0.80, 0.56),
	"track_03_sky_high_water_park": Color(0.54, 0.84, 1.0),
	"track_04_frozen_arctic_rapids": Color(0.76, 0.90, 1.0),
}

static var _cache: Dictionary = {} # key (String) -> ImageTexture


static func get_cached(key: String) -> Texture2D:
	return _cache.get(key) as Texture2D


static func has_cached(key: String) -> bool:
	return _cache.has(key)


## Renders all character and raft studio thumbnails into the static cache cleanly.
func bake_all_async(character_scenes: Dictionary, raft_configs: Dictionary) -> void:
	if _cache.size() >= character_scenes.size() + raft_configs.size() + 3:
		return

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.size = THUMB_SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.97, 1.0)
	env.ambient_light_energy = 1.1
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-34.0, 145.0, 0.0)
	key_light.light_energy = 1.3
	key_light.light_color = Color(1.0, 0.98, 0.93)
	vp.add_child(key_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-20.0, -35.0, 0.0)
	fill_light.light_energy = 0.65
	fill_light.light_color = Color(0.82, 0.93, 1.0)
	vp.add_child(fill_light)

	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.current = true
	vp.add_child(cam)

	var stage := Node3D.new()
	vp.add_child(stage)

	# 1. Characters (wait for GlbAutoFit deferred fitting, center at origin, then frame nicely)
	for cid: String in character_scenes:
		var cache_key := "char:" + cid
		if _cache.has(cache_key):
			continue
		var path: String = str(character_scenes[cid])
		if not ResourceLoader.exists(path):
			continue
		var packed := load(path) as PackedScene
		if not packed:
			continue
		var pivot := Node3D.new()
		stage.add_child(pivot)
		var inst := packed.instantiate()
		if inst is PlayerController:
			(inst as PlayerController).set_physics_process(false)
			(inst as PlayerController).set_process(false)
		pivot.add_child(inst)
		await _wait_render_frames(3)
		var bounds: AABB = _compute_world_aabb(inst)
		var yaw: float = 160.0 if GLB_PLUS_Z_CHARS.has(cid) else -18.0
		pivot.rotation_degrees = Vector3(0.0, yaw, 0.0)
		var focus := Vector3(0.0, 0.72, 0.0)
		var dist: float = 3.2
		if cid == "panda":
			# Po's skinned GLB has a -90 deg armature bind rotation whose rest AABB
			# misreports bottom Y and extends taller (~2.5m) with VisualRoot+AutoFit scaling.
			if inst is Node3D:
				(inst as Node3D).position = Vector3(0.0, -0.65, -1.15)
			focus = Vector3(0.0, 1.7, 0.0)
			dist = 6.4
		else:
			if inst is Node3D and bounds.size.length_squared() > 0.001:
				var c: Vector3 = bounds.get_center()
				(inst as Node3D).position = Vector3(-c.x, -bounds.position.y, -c.z)
			if cid == "red_panda":
				focus = Vector3(0.0, 0.42, 0.0)
				dist = 2.4
		cam.position = focus + Vector3(0.0, dist * 0.12, -dist)
		cam.look_at(focus, Vector3.UP)
		if not await _wait_render_frames(2):
			vp.queue_free()
			return
		_store_snapshot(vp, cache_key)
		pivot.queue_free()
		if not await _wait_render_frames(1):
			vp.queue_free()
			return

	# 2. Rafts
	for rid: String in raft_configs:
		var cache_key := "raft:" + rid
		if _cache.has(cache_key):
			continue
		var cfg: Dictionary = raft_configs[rid]
		var rpath: String = str(cfg.get("path", ""))
		if not ResourceLoader.exists(rpath):
			continue
		var packed := load(rpath) as PackedScene
		if not packed:
			continue
		var fitter := GlbAutoFit.new()
		fitter.target_width = float(cfg.get("width", 4.2))
		fitter.bottom_y_offset = float(cfg.get("bottom_y", -0.24))
		fitter.isolate_node_name = str(cfg.get("isolate", ""))
		fitter.add_child(packed.instantiate())
		stage.add_child(fitter)
		stage.rotation_degrees = Vector3(0.0, -28.0, 0.0)
		if not await _wait_render_frames(3):
			vp.queue_free()
			return
		var bounds: AABB = _compute_world_aabb(fitter)
		var center: Vector3 = bounds.get_center() if bounds.size.length_squared() > 0.001 else Vector3(0.0, 0.15, 0.0)
		var span: float = maxf(bounds.size.x, maxf(bounds.size.z, bounds.size.y))
		span = clampf(span, 2.0, 6.5)
		var dist: float = (span * 0.5) / tan(deg_to_rad(cam.fov * 0.5)) * 1.35
		cam.position = center + Vector3(0.0, dist * 0.52, dist * 0.88)
		cam.look_at(center, Vector3.UP)
		if not await _wait_render_frames(2):
			vp.queue_free()
			return
		_store_snapshot(vp, cache_key)
		fitter.queue_free()
		stage.rotation_degrees = Vector3.ZERO
		if not await _wait_render_frames(1):
			vp.queue_free()
			return

	# 3. Hats & Glasses
	var cos_items: Array = [
		["cos:crown", "crown", "none"],
		["cos:pirate", "pirate", "none"],
		["cos:shades", "none", "shades"],
	]
	for entry: Array in cos_items:
		var key := str(entry[0])
		if _cache.has(key):
			continue
		var cos := CharacterCosmetics.new()
		stage.add_child(cos)
		cos.apply_cosmetics(str(entry[1]), str(entry[2]))
		cos.rotation_degrees = Vector3(0.0, -18.0, 0.0)
		if not await _wait_render_frames(2):
			vp.queue_free()
			return
		var bounds: AABB = _compute_world_aabb(cos)
		var center: Vector3 = bounds.get_center() if bounds.size.length_squared() > 0.001 else Vector3(0.0, 0.9, 0.0)
		var span: float = maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
		span = clampf(span, 0.35, 1.2)
		var dist: float = (span * 0.5) / tan(deg_to_rad(cam.fov * 0.5)) * 1.65
		cam.position = center + Vector3(-dist * 0.18, dist * 0.2, -dist)
		cam.look_at(center, Vector3.UP)
		if not await _wait_render_frames(2):
			vp.queue_free()
			return
		_store_snapshot(vp, key)
		cos.queue_free()
		if not await _wait_render_frames(1):
			vp.queue_free()
			return

	vp.queue_free()


## Renders scenic 16:9 environment snapshots for each TrackDefinition into cache ("track:<id>").
func bake_tracks_async(tracks: Array[TrackDefinition]) -> void:
	var missing: Array[TrackDefinition] = []
	for t: TrackDefinition in tracks:
		if t and t.track_scene and not _cache.has("track:" + t.track_id):
			missing.append(t)
	if missing.is_empty():
		return

	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.size = TRACK_THUMB_SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_2X
	add_child(vp)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.58, 0.86, 0.99)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.94, 0.97, 1.0)
	env.ambient_light_energy = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.90, 1.0)
	env.fog_density = 0.0055
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	vp.add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
	sun.light_energy = 1.25
	sun.light_color = Color(1.0, 0.97, 0.90)
	vp.add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-20.0, -145.0, 0.0)
	fill.light_energy = 0.45
	fill.light_color = Color(0.78, 0.90, 1.0)
	vp.add_child(fill)

	var cam := Camera3D.new()
	cam.fov = 54.0
	cam.far = 360.0
	cam.current = true
	vp.add_child(cam)

	for t: TrackDefinition in missing:
		var sky_col: Color = TRACK_SKY_COLORS.get(t.track_id, Color(0.58, 0.86, 0.99))
		env.background_color = sky_col
		env.fog_light_color = sky_col.lightened(0.22)

		var inst := t.track_scene.instantiate()
		vp.add_child(inst)
		cam.position = t.spawn_position + Vector3(-2.6, 8.2, 10.5)
		cam.look_at(t.spawn_position + Vector3(0.5, 0.2, -30.0), Vector3.UP)
		if not await _wait_render_frames(3):
			vp.queue_free()
			return

		var tex: ViewportTexture = vp.get_texture()
		if tex:
			var img: Image = tex.get_image()
			if img and not img.is_empty():
				_cache["track:" + t.track_id] = ImageTexture.create_from_image(img)

		inst.queue_free()
		if not await _wait_render_frames(1):
			vp.queue_free()
			return

	vp.queue_free()


func _compute_world_aabb(root_node: Node) -> AABB:
	var has_box := false
	var acc := AABB()
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if not mi or not mi.visible or not mi.mesh:
			continue
		var local_box: AABB = mi.get_aabb()
		var world_box: AABB = mi.global_transform * local_box
		if not has_box:
			acc = world_box
			has_box = true
		else:
			acc = acc.merge(world_box)
	return acc


func _wait_render_frames(count: int) -> bool:
	for i: int in range(count):
		var tree: SceneTree = get_tree() if is_inside_tree() else null
		if not tree:
			return false
		await tree.process_frame
	return is_inside_tree() and get_tree() != null


func _store_snapshot(vp: SubViewport, key: String) -> void:
	var tex: ViewportTexture = vp.get_texture()
	if not tex:
		return
	var img: Image = tex.get_image()
	if not img or img.is_empty():
		return
	var used: Rect2i = img.get_used_rect()
	if used.size.x > 4 and used.size.y > 4:
		var side: int = maxi(used.size.x, used.size.y)
		var pad: int = maxi(8, int(round(float(side) * 0.14)))
		var canvas_side: int = side + pad * 2
		var sq := Image.create_empty(canvas_side, canvas_side, false, Image.FORMAT_RGBA8)
		var dst := Vector2i((canvas_side - used.size.x) / 2, (canvas_side - used.size.y) / 2)
		sq.blit_rect(img, used, dst)
		sq.resize(FINAL_SIZE, FINAL_SIZE, Image.INTERPOLATE_LANCZOS)
		_cache[key] = ImageTexture.create_from_image(sq)
	else:
		_cache[key] = ImageTexture.create_from_image(img)
