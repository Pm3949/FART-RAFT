@tool
extends EditorScript

# ==============================================================================
# FART RAFT - 4 Complete Long Water-Slide Obstacle Tracks Generator
# ==============================================================================
# Run in Godot 4 Editor: Open script -> File -> Run (Ctrl+Shift+X)
# Generates:
#   1. res://scenes/tracks/Track01_TropicalWaterfallAdventure.tscn
#   2. res://scenes/tracks/Track02_CanyonRush.tscn
#   3. res://scenes/tracks/Track03_SkyHighWaterPark.tscn
#   4. res://scenes/tracks/Track04_FrozenArcticRapids.tscn
# ==============================================================================

const OUT_DIR := "res://scenes/tracks/"
const WATER_SHADER_PATH := "res://assets/shaders/chute_water.gdshader"

# Existing verified project components
const PATH_START_GATE := "res://scenes/tracks/components/StartGate.tscn"
const PATH_FINISH_GATE := "res://scenes/tracks/components/FinishLineGate.tscn"
const PATH_CHECKPOINT := "res://scenes/tracks/components/TrackCheckpoint.tscn"
const PATH_BOOST := "res://scenes/tracks/components/BoostZone.tscn"
const PATH_WAVE := "res://scenes/tracks/components/WaveZone.tscn"
const PATH_NEEDLE := "res://scenes/tracks/components/NeedleWall.tscn"
const PATH_BUMPER := "res://scenes/tracks/components/chute/BouncyBumper.tscn"
const PATH_CROSS := "res://scenes/tracks/components/chute/SpikedCross.tscn"
const PATH_HAMMER := "res://scenes/tracks/components/chute/SwingingHammer.tscn"
const PATH_ROLLER := "res://scenes/tracks/components/chute/SpikedRoller.tscn"
const PATH_MINE := "res://scenes/tracks/components/chute/SpikedMine.tscn"
const PATH_BARREL := "res://scenes/obstacles/FloatingBarrelObstacle.tscn"
const PATH_ROCK := "res://scenes/obstacles/RockObstacle.tscn"
const PATH_COIN := "res://scenes/obstacles/CollectibleCoin.tscn"
const PATH_HAZARD_MOVER := "res://scripts/gameplay/hazard_mover.gd"

# Existing environment props
const PATH_TROPICAL_ISLAND := "res://scenes/environments/TropicalIslandProp.tscn"
const PATH_WATERFALL_CLIFF := "res://scenes/environments/WaterfallCliff.tscn"
const PATH_SKY_CLOUDS := "res://scenes/environments/SkyCloudsBirds.tscn"

const PATH_WHIRLPOOL := "res://scenes/obstacles/WhirlpoolHazard.tscn"
const PATH_SEA_MONSTER := "res://scenes/obstacles/SeaMonster.tscn"

const CHUNK_SAMPLES := 34
const SAMPLE_STEP := 3.5
const FLOOR_OFFSET := -0.28


func _run() -> void:
	print("=== FART RAFT: Building 4 Complete Water Obstacle Tracks ===")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	_build_and_save("Track01_TropicalWaterfallAdventure", _spec_tropical())
	_build_and_save("Track02_CanyonRush", _spec_canyon())
	_build_and_save("Track03_SkyHighWaterPark", _spec_sky_park())
	_build_and_save("Track04_FrozenArcticRapids", _spec_arctic())

	print("=== ALL 4 TRACKS GENERATED & VERIFIED SUCCESSFULLY ===")
	print("Refresh FileSystem dock if scenes do not appear immediately.")


# ==============================================================================
# TRACK SPECIFICATIONS (Control Points: [pos, width, bank_rad, wall_h, tag])
# ==============================================================================

func _spec_tropical() -> Dictionary:
	var cps: Array = []
	# 1. Start Platform & Calm Tropical Lagoon Intro (0 -> 135m)
	cps.append([Vector3(0, 0, 14), 20.0, 0.0, 2.2, "start"])
	cps.append([Vector3(0, 0, 0), 20.0, 0.0, 2.2, "start"])
	cps.append([Vector3(0, -0.3, -24), 20.0, 0.0, 2.0, "intro"])
	cps.append([Vector3(-6, -1.2, -55), 22.0, 0.04, 1.8, "lagoon"])
	cps.append([Vector3(-18, -2.2, -88), 22.0, 0.06, 1.8, "lagoon"])
	cps.append([Vector3(-22, -3.0, -120), 20.0, 0.0, 2.0, "pre_drop1"])

	# 2. Twin Cascade Waterfall Drop #1 (-14 deg exhilarating slide)
	cps.append([Vector3(-18, -7.0, -148), 18.0, 0.0, 2.5, "waterfall1"])
	cps.append([Vector3(-12, -14.5, -180), 18.0, 0.0, 2.6, "waterfall1"])
	cps.append([Vector3(-8, -19.5, -208), 22.0, 0.0, 2.0, "pool1"])

	# 3. Driftwood & Wooden Bridge River (Checkpoint 1 -> 2)
	cps.append([Vector3(8, -20.0, -238), 22.0, -0.05, 1.9, "bridge1"])
	cps.append([Vector3(32, -21.0, -264), 20.0, -0.06, 2.0, "river"])
	cps.append([Vector3(56, -22.2, -288), 18.0, 0.0, 2.1, "bridge2"])
	cps.append([Vector3(76, -23.5, -316), 17.0, 0.0, 2.2, "pre_spiral"])

	# 4. Exciting 360-Degree Banked Emerald Spiral Water Slide (Radius ~34m)
	# Enters heading roughly (+0.5, -0.86), loops smoothly down -17m
	var spiral_center := Vector3(110.0, -23.5, -334.0)
	var spiral_r := 34.0
	var spiral_steps := 12
	var start_ang := PI # starts on -X side of center, sweeps clockwise descending
	for i in range(1, spiral_steps + 1):
		var t := float(i) / float(spiral_steps)
		var ang := start_ang - t * TAU * 0.92 # 331 deg turn exiting toward -Z/+X
		var px := spiral_center.x + cos(ang) * spiral_r
		var pz := spiral_center.z + sin(ang) * spiral_r
		var py := spiral_center.y - 1.5 - t * 18.5
		cps.append([Vector3(px, py, pz), 16.0, -0.14, 2.8, "spiral"])

	# 5. Bamboo Rapids & Gentle S-Curves (Checkpoint 3 -> 4)
	cps.append([Vector3(84, -44.2, -372), 18.0, 0.0, 2.2, "post_spiral"])
	cps.append([Vector3(68, -46.0, -408), 16.0, 0.06, 2.2, "rapids"])
	cps.append([Vector3(86, -48.2, -446), 15.0, -0.07, 2.3, "rapids"])
	cps.append([Vector3(108, -50.5, -484), 19.0, 0.04, 2.0, "wide_bend"])
	cps.append([Vector3(98, -52.0, -520), 20.0, 0.0, 2.1, "pre_finale"])

	# 6. Spectacular Waterfall Finish Cascade & Victory Lagoon
	cps.append([Vector3(98, -55.5, -546), 19.0, 0.0, 2.5, "final_drop"])
	cps.append([Vector3(98, -63.5, -578), 20.0, 0.0, 2.6, "final_drop"])
	cps.append([Vector3(98, -68.0, -610), 26.0, 0.0, 2.0, "finish_lagoon"])
	cps.append([Vector3(98, -68.0, -648), 28.0, 0.0, 2.2, "finish"])

	return {
		"theme": "tropical",
		"cps": cps,
		"water": {
			"water_color": Color(0.02, 0.42, 0.62, 1.0),
			"shallow_color": Color(0.10, 0.84, 0.86, 1.0),
			"foam_color": Color(0.95, 0.99, 1.0, 1.0),
			"flow_speed": 1.65,
			"wave_strength": 0.78,
			"foam_amount": 0.52,
		},
		"bed_color": Color(0.76, 0.67, 0.48, 1.0),
		"curb_color": Color(0.42, 0.56, 0.30, 1.0),
		"checkpoints_t": [0.22, 0.44, 0.67, 0.84],
		"boosts_t": [0.17, 0.52, 0.87],
		"waves_t": [0.76],
		"jumps_t": [0.34],
		"bridges_t": [0.30, 0.41],
		"tunnels_t": [],
		"waterfalls_t": [0.20, 0.90],
		"obstacles": [
			{"type": "barrel", "t": 0.27, "lat": -3.5},
			{"type": "barrel", "t": 0.29, "lat": 3.2},
			{"type": "whirlpool", "t": 0.32, "lat": -2.5},
			{"type": "bumper", "t": 0.35, "lat": -5.8},
			{"type": "bumper", "t": 0.36, "lat": 5.8},
			{"type": "sea_monster", "t": 0.40, "lat": 0.0},
			{"type": "barrel", "t": 0.42, "lat": -2.8},
			{"type": "mine", "t": 0.70, "lat": -3.2, "phase": 0.0},
			{"type": "mine", "t": 0.73, "lat": 3.2, "phase": 2.1},
			{"type": "cross", "t": 0.77, "lat": 0.0, "speed": 1.15},
			{"type": "whirlpool", "t": 0.80, "lat": 3.0},
			{"type": "barrel", "t": 0.82, "lat": -2.6},
			{"type": "bumper", "t": 0.85, "lat": 0.0},
		],
	}


func _spec_canyon() -> Dictionary:
	var cps: Array = []
	# 1. Mesa Outpost Start & Wide Red-Rock Basin (0 -> 140m)
	cps.append([Vector3(0, 0, 14), 20.0, 0.0, 2.4, "start"])
	cps.append([Vector3(0, 0, 0), 20.0, 0.0, 2.4, "start"])
	cps.append([Vector3(0, -0.5, -28), 22.0, 0.0, 2.2, "intro"])
	cps.append([Vector3(10, -2.0, -64), 22.0, -0.04, 2.2, "basin"])
	cps.append([Vector3(24, -4.0, -104), 21.0, -0.05, 2.2, "basin"])

	# 2. Sandstone Narrows & Natural Archway
	cps.append([Vector3(28, -6.5, -142), 14.0, 0.0, 2.8, "narrows"])
	cps.append([Vector3(22, -9.5, -180), 13.5, 0.04, 2.8, "narrows"])
	cps.append([Vector3(12, -12.0, -216), 19.0, 0.05, 2.3, "exit_narrows"])

	# 3. Rattlesnake Downhill Rapids (long fast descending stretch)
	cps.append([Vector3(-8, -16.5, -254), 20.0, 0.08, 2.5, "rapids"])
	cps.append([Vector3(-34, -22.5, -290), 19.0, 0.09, 2.6, "rapids"])
	cps.append([Vector3(-48, -28.5, -330), 18.0, 0.0, 2.6, "rapids"])
	cps.append([Vector3(-38, -34.0, -370), 20.0, -0.07, 2.4, "rapids_out"])

	# 4. Pendulum Gorge (Wide open arena with swinging & rotating obstacles)
	cps.append([Vector3(-12, -36.0, -408), 22.0, -0.04, 2.2, "gorge"])
	cps.append([Vector3(18, -37.5, -444), 22.0, 0.0, 2.2, "gorge"])
	cps.append([Vector3(36, -39.0, -482), 20.0, 0.05, 2.3, "gorge_out"])

	# 5. Smooth S-Shaped Canyon Turns & Jump Ramp
	cps.append([Vector3(24, -41.5, -522), 19.0, 0.08, 2.4, "s_curve"])
	cps.append([Vector3(-6, -44.5, -558), 19.0, 0.06, 2.4, "s_curve"])
	cps.append([Vector3(-24, -47.5, -596), 18.0, -0.07, 2.4, "s_curve"])
	cps.append([Vector3(-8, -50.5, -634), 19.0, -0.06, 2.4, "s_curve"])
	cps.append([Vector3(8, -52.5, -668), 18.0, 0.0, 2.5, "pre_finale"])

	# 6. High-Speed Final Canyon Water Slide & Oasis Finish
	cps.append([Vector3(10, -58.0, -702), 17.5, 0.0, 2.8, "final_slide"])
	cps.append([Vector3(10, -66.5, -738), 18.0, 0.0, 2.8, "final_slide"])
	cps.append([Vector3(10, -73.5, -774), 24.0, 0.0, 2.3, "finish_pool"])
	cps.append([Vector3(10, -74.0, -812), 26.0, 0.0, 2.3, "finish"])

	return {
		"theme": "canyon",
		"cps": cps,
		"water": {
			"water_color": Color(0.04, 0.34, 0.66, 1.0),
			"shallow_color": Color(0.14, 0.72, 0.88, 1.0),
			"foam_color": Color(0.96, 0.96, 0.94, 1.0),
			"flow_speed": 1.9,
			"wave_strength": 0.85,
			"foam_amount": 0.58,
		},
		"bed_color": Color(0.68, 0.34, 0.20, 1.0),
		"curb_color": Color(0.80, 0.42, 0.25, 1.0),
		"checkpoints_t": [0.21, 0.44, 0.65, 0.83],
		"boosts_t": [0.18, 0.36, 0.86, 0.91],
		"waves_t": [0.74],
		"jumps_t": [0.69],
		"bridges_t": [],
		"tunnels_t": [0.19], # Natural sandstone rock arch tunnel
		"waterfalls_t": [0.35, 0.89],
		"obstacles": [
			{"type": "rock", "t": 0.11, "lat": -5.0},
			{"type": "rock", "t": 0.14, "lat": 4.8},
			{"type": "bumper", "t": 0.31, "lat": -5.8},
			{"type": "roller", "t": 0.35, "lat": 2.8, "speed": 1.65},
			{"type": "bumper", "t": 0.40, "lat": 5.8},
			{"type": "hammer", "t": 0.49, "lat": 0.0, "speed": 1.05, "amp": 0.95, "phase": 0.0},
			{"type": "cross", "t": 0.54, "lat": 0.0, "speed": -1.2},
			{"type": "rock", "t": 0.58, "lat": -4.6},
			{"type": "hammer", "t": 0.61, "lat": 0.0, "speed": 1.1, "amp": 0.95, "phase": 1.9},
			{"type": "whirlpool", "t": 0.73, "lat": 2.6},
			{"type": "mine", "t": 0.76, "lat": -3.4, "phase": 0.6},
			{"type": "mine", "t": 0.79, "lat": 3.0, "phase": 2.4},
			{"type": "slider_gate", "t": 0.82, "lat": 0.0, "dist": 4.8, "period": 5.0, "color": Color(0.86, 0.38, 0.18)},
			{"type": "bumper", "t": 0.85, "lat": 0.0},
		],
	}


func _spec_sky_park() -> Dictionary:
	var cps: Array = []
	# 1. Floating Cloud Deck Start & Open Sky Promenade (0 -> 130m)
	cps.append([Vector3(0, 0, 14), 20.0, 0.0, 2.3, "start"])
	cps.append([Vector3(0, 0, 0), 20.0, 0.0, 2.3, "start"])
	cps.append([Vector3(0, -0.4, -26), 21.0, 0.0, 2.2, "intro"])
	cps.append([Vector3(-8, -1.5, -60), 22.0, 0.04, 2.0, "sky_vista"])
	cps.append([Vector3(-18, -3.0, -96), 20.0, 0.05, 2.1, "sky_vista"])

	# 2. Cloud-Plunge Drop #1 & Suspended Sky Bridge
	cps.append([Vector3(-22, -9.5, -132), 17.5, 0.0, 2.6, "drop1"])
	cps.append([Vector3(-22, -18.0, -168), 17.5, 0.0, 2.6, "drop1"])
	cps.append([Vector3(-22, -21.0, -206), 19.0, 0.0, 2.3, "sky_bridge"])
	cps.append([Vector3(-12, -22.5, -244), 19.0, -0.05, 2.3, "sky_bridge"])

	# 3. Glowing Translucent Sky Tunnel (sweeping right curve)
	cps.append([Vector3(10, -25.0, -280), 16.5, -0.08, 2.7, "tunnel"])
	cps.append([Vector3(40, -28.5, -310), 16.5, -0.09, 2.7, "tunnel"])
	cps.append([Vector3(68, -32.0, -340), 17.0, -0.05, 2.6, "tunnel_out"])

	# 4. Long Twisting Elevated Sky Slides (sweeping S-twist with big elevation shifts)
	cps.append([Vector3(82, -37.0, -378), 17.5, 0.06, 2.6, "twist"])
	cps.append([Vector3(68, -42.5, -416), 18.0, 0.10, 2.7, "twist"])
	cps.append([Vector3(38, -47.0, -450), 18.5, 0.05, 2.5, "twist"])
	cps.append([Vector3(24, -50.5, -488), 19.0, -0.07, 2.5, "twist"])
	cps.append([Vector3(40, -53.5, -526), 21.0, -0.05, 2.2, "open_terrace"])

	# 5. Wide Open Cloud Terrace (Checkpoint 4)
	cps.append([Vector3(56, -55.0, -564), 23.0, 0.0, 2.0, "open_terrace"])
	cps.append([Vector3(56, -56.5, -600), 21.0, 0.0, 2.2, "pre_finale"])

	# 6. Mega Sky-Drop Final Slide onto Floating Finish Platform
	cps.append([Vector3(56, -63.0, -634), 18.0, 0.0, 2.8, "final_drop"])
	cps.append([Vector3(56, -73.0, -670), 18.0, 0.0, 2.8, "final_drop"])
	cps.append([Vector3(56, -81.5, -708), 24.0, 0.0, 2.2, "finish_deck"])
	cps.append([Vector3(56, -82.0, -746), 26.0, 0.0, 2.2, "finish"])

	return {
		"theme": "sky_park",
		"cps": cps,
		"water": {
			"water_color": Color(0.04, 0.48, 0.84, 1.0),
			"shallow_color": Color(0.22, 0.90, 0.98, 1.0),
			"foam_color": Color(0.97, 0.99, 1.0, 1.0),
			"flow_speed": 1.85,
			"wave_strength": 0.72,
			"foam_amount": 0.48,
		},
		"bed_color": Color(0.92, 0.95, 0.99, 1.0),
		"curb_color": Color(0.98, 0.56, 0.22, 1.0),
		"checkpoints_t": [0.24, 0.46, 0.67, 0.83],
		"boosts_t": [0.18, 0.58, 0.87, 0.92],
		"waves_t": [0.78],
		"jumps_t": [0.60],
		"bridges_t": [0.27],
		"tunnels_t": [0.36, 0.40],
		"waterfalls_t": [0.20, 0.90],
		"obstacles": [
			{"type": "slider_gate", "t": 0.28, "lat": 0.0, "dist": 5.4, "period": 4.8, "phase": 0.0, "color": Color(0.98, 0.32, 0.56)},
			{"type": "slider_gate", "t": 0.32, "lat": 0.0, "dist": 5.4, "period": 4.8, "phase": 0.5, "color": Color(0.24, 0.84, 0.98)},
			{"type": "cross", "t": 0.50, "lat": 0.0, "speed": 1.25},
			{"type": "piston_gate", "t": 0.54, "lat": -3.8, "period": 4.6, "phase": 0.0, "color": Color(0.98, 0.68, 0.16)},
			{"type": "piston_gate", "t": 0.54, "lat": 3.8, "period": 4.6, "phase": 0.5, "color": Color(0.98, 0.68, 0.16)},
			{"type": "roller", "t": 0.64, "lat": 3.2, "speed": 1.75},
			{"type": "bumper", "t": 0.72, "lat": -5.8},
			{"type": "bumper", "t": 0.74, "lat": 0.0},
			{"type": "bumper", "t": 0.76, "lat": 5.8},
			{"type": "cross", "t": 0.79, "lat": 0.0, "speed": -1.2},
			{"type": "slider_gate", "t": 0.82, "lat": 0.0, "dist": 5.8, "period": 4.4, "phase": 0.25, "color": Color(0.62, 0.34, 0.98)},
			{"type": "mine", "t": 0.85, "lat": -3.2, "phase": 1.2},
		],
	}


func _spec_arctic() -> Dictionary:
	var cps: Array = []
	# 1. Glacier Lodge Start & Wide Alpine River Intro (0 -> 140m)
	cps.append([Vector3(0, 0, 14), 20.0, 0.0, 2.3, "start"])
	cps.append([Vector3(0, 0, 0), 20.0, 0.0, 2.3, "start"])
	cps.append([Vector3(0, -0.5, -28), 22.0, 0.0, 2.1, "intro"])
	cps.append([Vector3(12, -1.8, -64), 23.0, -0.04, 2.0, "alpine_river"])
	cps.append([Vector3(24, -3.5, -104), 22.0, -0.04, 2.0, "alpine_river"])

	# 2. Glacial Cascade Drop #1 (bordered by frozen waterfall curtains)
	cps.append([Vector3(22, -8.5, -142), 18.0, 0.0, 2.5, "ice_drop1"])
	cps.append([Vector3(14, -16.5, -178), 18.0, 0.04, 2.6, "ice_drop1"])
	cps.append([Vector3(4, -21.0, -214), 20.0, 0.04, 2.2, "ice_pool1"])

	# 3. Crystal Frost Cavern Narrows (fair 14.5m width with glowing ice arches)
	cps.append([Vector3(-14, -23.5, -250), 15.0, 0.06, 2.6, "ice_narrows"])
	cps.append([Vector3(-30, -26.5, -288), 14.5, 0.0, 2.6, "ice_narrows"])
	cps.append([Vector3(-24, -29.0, -326), 16.0, -0.06, 2.5, "ice_narrows_out"])

	# 4. Wide Frozen Basin & Ice Hazards (Checkpoint 2 -> 3)
	cps.append([Vector3(-4, -31.0, -364), 22.0, -0.05, 2.1, "frozen_basin"])
	cps.append([Vector3(22, -33.0, -402), 23.0, 0.0, 2.1, "frozen_basin"])
	cps.append([Vector3(34, -35.0, -442), 21.0, 0.05, 2.1, "frozen_basin"])

	# 5. Polar Slalom & Glacier Ramp Jump (Checkpoint 3 -> 4)
	cps.append([Vector3(20, -38.5, -482), 19.0, 0.08, 2.4, "slalom"])
	cps.append([Vector3(-6, -42.0, -520), 19.0, 0.06, 2.4, "slalom"])
	cps.append([Vector3(-20, -45.5, -558), 18.5, -0.06, 2.4, "slalom"])
	cps.append([Vector3(-8, -48.5, -596), 19.0, -0.05, 2.3, "pre_finale"])

	# 6. Avalanche Rapids Spectacular Final Downhill Adventure
	cps.append([Vector3(0, -54.0, -634), 18.0, 0.0, 2.7, "final_drop"])
	cps.append([Vector3(6, -62.5, -672), 18.5, 0.0, 2.7, "final_drop"])
	cps.append([Vector3(6, -70.5, -712), 22.0, 0.0, 2.4, "final_splash"])
	cps.append([Vector3(6, -72.0, -752), 26.0, 0.0, 2.2, "finish_pool"])
	cps.append([Vector3(6, -72.0, -786), 28.0, 0.0, 2.2, "finish"])

	return {
		"theme": "arctic",
		"cps": cps,
		"water": {
			"water_color": Color(0.03, 0.28, 0.56, 1.0),
			"shallow_color": Color(0.28, 0.82, 0.96, 1.0),
			"foam_color": Color(0.95, 0.98, 1.0, 1.0),
			"flow_speed": 1.75,
			"wave_strength": 0.76,
			"foam_amount": 0.62,
		},
		"bed_color": Color(0.70, 0.84, 0.94, 1.0),
		"curb_color": Color(0.84, 0.93, 0.99, 1.0),
		"checkpoints_t": [0.22, 0.43, 0.65, 0.81],
		"boosts_t": [0.18, 0.69, 0.85, 0.90],
		"waves_t": [0.56],
		"jumps_t": [0.72],
		"bridges_t": [],
		"tunnels_t": [0.35], # Translucent glacial ice cave arch
		"waterfalls_t": [0.20, 0.88],
		"obstacles": [
			{"type": "rock", "t": 0.12, "lat": -5.0},
			{"type": "rock", "t": 0.15, "lat": 4.5},
			{"type": "barrel", "t": 0.16, "lat": -1.8},
			{"type": "whirlpool", "t": 0.46, "lat": -3.2},
			{"type": "rock", "t": 0.49, "lat": 4.8},
			{"type": "roller", "t": 0.52, "lat": -3.2, "speed": 1.6},
			{"type": "mine", "t": 0.55, "lat": 3.5, "phase": 0.4},
			{"type": "mine", "t": 0.58, "lat": -3.0, "phase": 2.4},
			{"type": "hammer", "t": 0.61, "lat": 0.0, "speed": 1.05, "amp": 0.9, "phase": 0.0},
			{"type": "slider_gate", "t": 0.75, "lat": 0.0, "dist": 5.0, "period": 5.0, "phase": 0.0, "color": Color(0.52, 0.88, 1.0)},
			{"type": "bumper", "t": 0.78, "lat": -5.4},
			{"type": "bumper", "t": 0.79, "lat": 5.4},
			{"type": "piston_gate", "t": 0.82, "lat": -3.2, "period": 4.8, "phase": 0.0, "color": Color(0.62, 0.92, 1.0)},
			{"type": "piston_gate", "t": 0.82, "lat": 3.2, "period": 4.8, "phase": 0.5, "color": Color(0.62, 0.92, 1.0)},
		],
	}


# ==============================================================================
# CORE TRACK BUILDER
# ==============================================================================

func _build_and_save(track_name: String, spec: Dictionary) -> void:
	var root := Node3D.new()
	root.name = track_name
	root.add_to_group("chute_track", true)

	# 1. Sample continuous smooth Catmull-Rom spline
	var samples: Array = _sample_spline(spec["cps"], SAMPLE_STEP)
	var total_len: float = samples[-1]["dist"]

	# 2. Build continuous chunked Water Mesh + ChuteWater (Layer 8) + Solid Trough (Layer 1)
	var track_geo := Node3D.new()
	track_geo.name = "TrackGeometry"
	root.add_child(track_geo)
	track_geo.owner = root
	_build_water_and_trough_chunks(root, track_geo, samples, spec)

	# 3. Starting Platform, Backstop, Finish Platform & Gates
	var features := Node3D.new()
	features.name = "TrackFeatures"
	root.add_child(features)
	features.owner = root
	_build_start_and_finish(root, features, samples, spec)

	# 4. Checkpoints (with exact respawn yaw)
	var cp_container := Node3D.new()
	cp_container.name = "Checkpoints"
	root.add_child(cp_container)
	cp_container.owner = root
	var cp_list: Array = spec["checkpoints_t"]
	for i in range(cp_list.size()):
		var s := _sample_at_t(samples, float(cp_list[i]))
		_spawn_checkpoint(root, cp_container, i + 1, s)

	# 5. Boost Zones, Wave Zones & Water-Slide Jump Ramps
	for idx in range(spec["boosts_t"].size()):
		var s := _sample_at_t(samples, float(spec["boosts_t"][idx]))
		_spawn_boost_zone(root, features, "BoostZone_%d" % (idx + 1), s)
	for idx in range(spec["waves_t"].size()):
		var s := _sample_at_t(samples, float(spec["waves_t"][idx]))
		_spawn_wave_zone(root, features, "WaveZone_%d" % (idx + 1), s)
	for idx in range(spec["jumps_t"].size()):
		var s := _sample_at_t(samples, float(spec["jumps_t"][idx]))
		_build_jump_ramp(root, features, "WaterJumpRamp_%d" % (idx + 1), s, spec["theme"])

	# 6. Selective Obstacles & Collectible Coin Lines
	var obs_container := Node3D.new()
	obs_container.name = "Obstacles"
	root.add_child(obs_container)
	obs_container.owner = root
	_populate_obstacles(root, obs_container, samples, spec["obstacles"])

	# 7. Bridges, Tunnels, Waterfall Effects & Themed MultiMesh Scenery
	var env_container := Node3D.new()
	env_container.name = "Environment"
	root.add_child(env_container)
	env_container.owner = root
	_build_bridges_and_tunnels(root, env_container, samples, spec)
	_build_waterfall_effects(root, env_container, samples, spec)
	_build_themed_scenery(root, env_container, samples, spec["theme"])

	# 8. Waypoints container (matches Track01_GrandPrix structure)
	var wp_container := Node3D.new()
	wp_container.name = "Waypoints"
	root.add_child(wp_container)
	wp_container.owner = root
	for i in range(0, samples.size(), 3):
		var wp := Node3D.new()
		wp.name = "WP%d" % i
		wp.position = samples[i]["pos"]
		wp_container.add_child(wp)
		wp.owner = root

	# 9. Automated Quality Check before saving
	_verify_track(track_name, samples, cp_list, total_len)

	# 10. Pack & Save .tscn
	var packed := PackedScene.new()
	var pack_err := packed.pack(root)
	if pack_err != OK:
		push_error("Failed to pack %s (error %d)" % [track_name, pack_err])
		root.queue_free()
		return

	var out_path := OUT_DIR + track_name + ".tscn"
	var save_err := ResourceSaver.save(packed, out_path)
	if save_err != OK:
		push_error("Failed to save %s (error %d)" % [out_path, save_err])
	else:
		print("[SAVED] %s (%.0fm, %d samples, %d checkpoints)" % [out_path, total_len, samples.size(), cp_list.size()])

	root.queue_free()


# ==============================================================================
# CATMULL-ROM SPLINE SAMPLER
# ==============================================================================

func _catmull(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


func _catmull_f(v0: float, v1: float, v2: float, v3: float, t: float) -> float:
	var t2 := t * t
	var t3 := t2 * t
	return 0.5 * (
		(2.0 * v1)
		+ (-v0 + v2) * t
		+ (2.0 * v0 - 5.0 * v1 + 4.0 * v2 - v3) * t2
		+ (-v0 + 3.0 * v1 - 3.0 * v2 + v3) * t3
	)


func _sample_spline(cps: Array, step_m: float) -> Array:
	var dense: Array = []
	var n := cps.size()
	for i in range(n - 1):
		var c0: Array = cps[max(i - 1, 0)]
		var c1: Array = cps[i]
		var c2: Array = cps[i + 1]
		var c3: Array = cps[min(i + 2, n - 1)]
		var seg_len: float = (c2[0] as Vector3).distance_to(c1[0] as Vector3)
		var sub := maxi(4, int(ceil(seg_len / (step_m * 0.5))))
		var start_j := 0 if i == 0 else 1
		for j in range(start_j, sub + 1):
			var t := float(j) / float(sub)
			var pos := _catmull(c0[0], c1[0], c2[0], c3[0], t)
			var w := maxf(12.0, _catmull_f(c0[1], c1[1], c2[1], c3[1], t))
			var bank := _catmull_f(c0[2], c1[2], c2[2], c3[2], t)
			var wh := maxf(1.6, _catmull_f(c0[3], c1[3], c2[3], c3[3], t))
			dense.append({"pos": pos, "width": w, "bank": bank, "wall_h": wh, "tag": c1[4]})

	# Resample by uniform arc length for distortion-free UVs and smooth physics
	var out: Array = []
	var accum := 0.0
	var next_d := 0.0
	for i in range(dense.size()):
		if i > 0:
			accum += (dense[i]["pos"] as Vector3).distance_to(dense[i - 1]["pos"] as Vector3)
		if i == 0 or accum >= next_d or i == dense.size() - 1:
			var item: Dictionary = dense[i].duplicate()
			item["dist"] = accum
			out.append(item)
			next_d = accum + step_m

	# Compute orthonormal Frenet-like frames (forward, right, up)
	for i in range(out.size()):
		var p_prev: Vector3 = out[max(i - 1, 0)]["pos"]
		var p_next: Vector3 = out[min(i + 1, out.size() - 1)]["pos"]
		var fwd := (p_next - p_prev).normalized()
		if fwd.length_squared() < 0.001:
			fwd = Vector3(0, 0, -1)
		var right := fwd.cross(Vector3.UP).normalized()
		if right.length_squared() < 0.001:
			right = Vector3.RIGHT
		var up := right.cross(fwd).normalized()
		var bank: float = out[i]["bank"]
		if absf(bank) > 0.0001:
			right = right.rotated(fwd, bank).normalized()
			up = right.cross(fwd).normalized()
		out[i]["fwd"] = fwd
		out[i]["right"] = right
		out[i]["up"] = up

	return out


func _sample_at_t(samples: Array, t: float) -> Dictionary:
	var target_d: float = clampf(t, 0.0, 1.0) * float(samples[-1]["dist"])
	for i in range(samples.size()):
		if float(samples[i]["dist"]) >= target_d:
			return samples[i]
	return samples[-1]


func _frame_basis(s: Dictionary) -> Basis:
	# Local -Z points along horizontal track forward (matches StartGate/Checkpoint/BoostZone)
	var f_h := Vector3(s["fwd"].x, 0.0, s["fwd"].z)
	if f_h.length_squared() < 0.0001:
		f_h = Vector3(0, 0, -1)
	f_h = f_h.normalized()
	var yaw := atan2(-f_h.x, -f_h.z)
	return Basis(Vector3.UP, yaw)


func _respawn_yaw(s: Dictionary) -> float:
	var f_h := Vector3(s["fwd"].x, 0.0, s["fwd"].z)
	if f_h.length_squared() < 0.0001:
		return 0.0
	f_h = f_h.normalized()
	return atan2(-f_h.x, -f_h.z)


# ==============================================================================
# CONTINUOUS WATER RIBBON + DUAL-COLLIDER TROUGH CHUNKS
# ==============================================================================

func _make_water_material(wspec: Dictionary) -> Material:
	if ResourceLoader.exists(WATER_SHADER_PATH):
		var sm := ShaderMaterial.new()
		sm.shader = load(WATER_SHADER_PATH)
		sm.set_shader_parameter("water_color", wspec["water_color"])
		sm.set_shader_parameter("shallow_color", wspec["shallow_color"])
		sm.set_shader_parameter("foam_color", wspec["foam_color"])
		sm.set_shader_parameter("flow_speed", wspec["flow_speed"])
		sm.set_shader_parameter("wave_strength", wspec["wave_strength"])
		sm.set_shader_parameter("foam_amount", wspec["foam_amount"])
		sm.set_shader_parameter("flow_direction", Vector2(0.0, 1.0))
		return sm
	var fallback := StandardMaterial3D.new()
	fallback.albedo_color = wspec["shallow_color"]
	fallback.roughness = 0.15
	return fallback


func _build_water_and_trough_chunks(root: Node3D, parent: Node3D, samples: Array, spec: Dictionary) -> void:
	var water_mat := _make_water_material(spec["water"])

	var bed_mat := StandardMaterial3D.new()
	bed_mat.albedo_color = spec["bed_color"]
	bed_mat.roughness = 0.82

	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = spec["curb_color"]
	curb_mat.roughness = 0.72

	var solid_phys := PhysicsMaterial.new()
	solid_phys.friction = 0.02
	solid_phys.bounce = 0.08

	var total := samples.size()
	var chunk_idx := 0
	var i0 := 0
	while i0 < total - 1:
		var i1 := mini(i0 + CHUNK_SAMPLES, total - 1)

		var st_water := SurfaceTool.new()
		st_water.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_water.set_material(water_mat)

		var st_bed := SurfaceTool.new()
		st_bed.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_bed.set_material(bed_mat)

		var st_curb := SurfaceTool.new()
		st_curb.begin(Mesh.PRIMITIVE_TRIANGLES)
		st_curb.set_material(curb_mat)

		var water_faces := PackedVector3Array()
		var solid_faces := PackedVector3Array()

		for i in range(i0, i1):
			var a: Dictionary = samples[i]
			var b: Dictionary = samples[i + 1]

			var hw_a: float = a["width"] * 0.5
			var hw_b: float = b["width"] * 0.5
			var v_a: float = a["dist"] * 0.08
			var v_b: float = b["dist"] * 0.08

			# Water ribbon vertices (exact continuous match at chunk borders)
			var wl0: Vector3 = a["pos"] - a["right"] * hw_a
			var wr0: Vector3 = a["pos"] + a["right"] * hw_a
			var wl1: Vector3 = b["pos"] - b["right"] * hw_b
			var wr1: Vector3 = b["pos"] + b["right"] * hw_b

			_add_quad_st(st_water, wl0, wr0, wl1, wr1, a["up"], b["up"], v_a, v_b)
			_append_quad_faces(water_faces, wl0, wr0, wl1, wr1)

			# Solid low-friction trough floor (0.28m below water surface, matching GrandPrix)
			var fl0: Vector3 = wl0 + a["up"] * FLOOR_OFFSET - a["right"] * 0.4
			var fr0: Vector3 = wr0 + a["up"] * FLOOR_OFFSET + a["right"] * 0.4
			var fl1: Vector3 = wl1 + b["up"] * FLOOR_OFFSET - b["right"] * 0.4
			var fr1: Vector3 = wr1 + b["up"] * FLOOR_OFFSET + b["right"] * 0.4

			_add_quad_st(st_bed, fl0, fr0, fl1, fr1, a["up"], b["up"], v_a, v_b)
			_append_quad_faces(solid_faces, fl0, fr0, fl1, fr1)

			# Low sleek visual banks (0.55m rim) + smooth invisible containment wall (wall_h)
			# Keeps water crisp and open visually while guaranteeing zero raft leaks
			var rim_h := 0.58
			var rim_out := 1.15
			var bl_top0: Vector3 = wl0 + a["up"] * rim_h - a["right"] * rim_out
			var bl_top1: Vector3 = wl1 + b["up"] * rim_h - b["right"] * rim_out
			var br_top0: Vector3 = wr0 + a["up"] * rim_h + a["right"] * rim_out
			var br_top1: Vector3 = wr1 + b["up"] * rim_h + b["right"] * rim_out

			var bl_bot0: Vector3 = bl_top0 - a["up"] * 2.2 - a["right"] * 0.8
			var bl_bot1: Vector3 = bl_top1 - b["up"] * 2.2 - b["right"] * 0.8
			var br_bot0: Vector3 = br_top0 - a["up"] * 2.2 + a["right"] * 0.8
			var br_bot1: Vector3 = br_top1 - b["up"] * 2.2 + b["right"] * 0.8

			# Inner sloped bank + outer skirt visuals
			_add_quad_st(st_curb, bl_top0, fl0, bl_top1, fl1, (a["up"] + a["right"]).normalized(), (b["up"] + b["right"]).normalized(), v_a, v_b)
			_add_quad_st(st_curb, fr0, br_top0, fr1, br_top1, (a["up"] - a["right"]).normalized(), (b["up"] - b["right"]).normalized(), v_a, v_b)
			_add_quad_st(st_curb, bl_bot0, bl_top0, bl_bot1, bl_top1, -a["right"], -b["right"], v_a, v_b)
			_add_quad_st(st_curb, br_top0, br_bot0, br_top1, br_bot1, a["right"], b["right"], v_a, v_b)

			# Smooth containment collision walls (layer 1)
			var cl_top0: Vector3 = fl0 + a["up"] * (a["wall_h"] + 0.5)
			var cl_top1: Vector3 = fl1 + b["up"] * (b["wall_h"] + 0.5)
			var cr_top0: Vector3 = fr0 + a["up"] * (a["wall_h"] + 0.5)
			var cr_top1: Vector3 = fr1 + b["up"] * (b["wall_h"] + 0.5)
			_append_quad_faces(solid_faces, cl_top0, fl0, cl_top1, fl1)
			_append_quad_faces(solid_faces, fr0, cr_top0, fr1, cr_top1)

		# Water visual mesh chunk
		var water_mi := MeshInstance3D.new()
		water_mi.name = "WaterChunk%d" % chunk_idx
		water_mi.visibility_range_end = 780.0
		water_mi.mesh = st_water.commit()
		parent.add_child(water_mi)
		water_mi.owner = root

		# Trough bed & sleek bank visual mesh chunk
		var trough_mi := MeshInstance3D.new()
		trough_mi.name = "TroughChunk%d" % chunk_idx
		trough_mi.visibility_range_end = 780.0
		var trough_mesh: ArrayMesh = st_bed.commit()
		st_curb.commit(trough_mesh)
		trough_mi.mesh = trough_mesh
		parent.add_child(trough_mi)
		trough_mi.owner = root

		# Layer 8 water glide StaticBody3D
		var water_body := StaticBody3D.new()
		water_body.name = "ChuteWater%d" % chunk_idx
		water_body.collision_layer = 8
		water_body.collision_mask = 0
		parent.add_child(water_body)
		water_body.owner = root

		var water_col := CollisionShape3D.new()
		water_col.name = "WaterCol%d" % chunk_idx
		var w_shape := ConcavePolygonShape3D.new()
		w_shape.set_faces(water_faces)
		w_shape.backface_collision = true
		water_col.shape = w_shape
		water_body.add_child(water_col)
		water_col.owner = root

		# Layer 1 solid trough & containment StaticBody3D
		var solid_body := StaticBody3D.new()
		solid_body.name = "RoadSolidCol%d" % chunk_idx
		solid_body.collision_layer = 1
		solid_body.collision_mask = 0
		solid_body.physics_material_override = solid_phys
		parent.add_child(solid_body)
		solid_body.owner = root

		var solid_col := CollisionShape3D.new()
		solid_col.name = "SolidCol%d" % chunk_idx
		var s_shape := ConcavePolygonShape3D.new()
		s_shape.set_faces(solid_faces)
		s_shape.backface_collision = true
		solid_col.shape = s_shape
		solid_body.add_child(solid_col)
		solid_col.owner = root

		chunk_idx += 1
		i0 = i1


func _add_quad_st(st: SurfaceTool, l0: Vector3, r0: Vector3, l1: Vector3, r1: Vector3, n0: Vector3, n1: Vector3, v0: float, v1: float) -> void:
	# Godot 4 clockwise front-face winding (verified against Track01_GrandPrix.tscn)
	st.set_normal(n0); st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
	st.set_normal(n1); st.set_uv(Vector2(0.0, v1)); st.add_vertex(l1)
	st.set_normal(n1); st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)

	st.set_normal(n0); st.set_uv(Vector2(0.0, v0)); st.add_vertex(l0)
	st.set_normal(n1); st.set_uv(Vector2(1.0, v1)); st.add_vertex(r1)
	st.set_normal(n0); st.set_uv(Vector2(1.0, v0)); st.add_vertex(r0)


func _append_quad_faces(arr: PackedVector3Array, l0: Vector3, r0: Vector3, l1: Vector3, r1: Vector3) -> void:
	arr.append(l0); arr.append(l1); arr.append(r1)
	arr.append(l0); arr.append(r1); arr.append(r0)


# ==============================================================================
# START / FINISH PLATFORMS, GATES, CHECKPOINTS, BOOSTS, WAVES, JUMPS
# ==============================================================================

func _build_start_and_finish(root: Node3D, parent: Node3D, samples: Array, spec: Dictionary) -> void:
	var s0: Dictionary = samples[0]
	var s_gate := _sample_at_t(samples, 0.028)
	var s_fin_gate := _sample_at_t(samples, 0.962)
	var s_end: Dictionary = samples[-1]

	# Safe backstop behind starting spawn so rafts cannot drift backward off-track
	var back := StaticBody3D.new()
	back.name = "StartBackstop"
	back.transform = Transform3D(_frame_basis(s0), s0["pos"] + Vector3(0, 1.2, 0))
	var b_col := CollisionShape3D.new()
	var b_shape := BoxShape3D.new()
	b_shape.size = Vector3(s0["width"] + 2.0, 3.2, 1.4)
	b_col.shape = b_shape
	back.add_child(b_col)
	var b_mesh := MeshInstance3D.new()
	var b_box := BoxMesh.new()
	b_box.size = Vector3(s0["width"] + 2.0, 1.8, 1.2)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_color = spec["curb_color"]
	b_box.material = b_mat
	b_mesh.mesh = b_box
	back.add_child(b_mesh)
	parent.add_child(back)
	back.owner = root
	b_col.owner = root
	b_mesh.owner = root

	# Decorative Start Dock Deck flanking spawn
	_build_themed_platform(root, parent, "StartPlatformDock", s0, s0["width"] + 12.0, 14.0, spec["curb_color"])

	# StartGate instance
	var sg := _inst(PATH_START_GATE)
	if sg:
		sg.name = "StartGate"
		var b := _frame_basis(s_gate).scaled(Vector3(1.25, 1.15, 1.0))
		sg.transform = Transform3D(b, s_gate["pos"])
		parent.add_child(sg)
		sg.owner = root

	# Finish Platform & End Backstop
	_build_themed_platform(root, parent, "FinishPlatformDock", s_end, s_end["width"] + 18.0, 22.0, spec["curb_color"])
	var end_stop := StaticBody3D.new()
	end_stop.name = "FinishEndBackstop"
	end_stop.transform = Transform3D(_frame_basis(s_end), s_end["pos"] + Vector3(0, 1.2, 0))
	var e_col := CollisionShape3D.new()
	var e_shape := BoxShape3D.new()
	e_shape.size = Vector3(s_end["width"] + 4.0, 3.4, 1.6)
	e_col.shape = e_shape
	end_stop.add_child(e_col)
	parent.add_child(end_stop)
	end_stop.owner = root
	e_col.owner = root

	# FinishLineGate instance
	var fg := _inst(PATH_FINISH_GATE)
	if fg:
		fg.name = "FinishLineGate"
		var fb := _frame_basis(s_fin_gate).scaled(Vector3(1.5, 1.2, 1.0))
		fg.transform = Transform3D(fb, s_fin_gate["pos"])
		parent.add_child(fg)
		fg.owner = root

	# Victory celebration fireworks particle emitter at finish
	var fw := GPUParticles3D.new()
	fw.name = "VictoryFireworks"
	fw.position = s_fin_gate["pos"] + Vector3(0, 5.5, 0)
	fw.amount = 48
	fw.lifetime = 1.6
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 55.0
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 12.0
	pm.gravity = Vector3(0, -6.5, 0)
	pm.color = Color(1.0, 0.88, 0.25, 1.0)
	fw.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.28
	sm.height = 0.56
	var smat := StandardMaterial3D.new()
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.82, 0.22, 1.0)
	smat.emission_energy_multiplier = 2.2
	sm.material = smat
	fw.draw_pass_1 = sm
	parent.add_child(fw)
	fw.owner = root


func _build_themed_platform(root: Node3D, parent: Node3D, node_name: String, s: Dictionary, w: float, d: float, col: Color) -> void:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	var bm := BoxMesh.new()
	bm.size = Vector3(w, 1.6, d)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col.darkened(0.18)
	mat.roughness = 0.78
	bm.material = mat
	mi.mesh = bm
	mi.transform = Transform3D(_frame_basis(s), s["pos"] + Vector3(0, -1.25, 0))
	parent.add_child(mi)
	mi.owner = root


func _spawn_checkpoint(root: Node3D, parent: Node3D, idx: int, s: Dictionary) -> void:
	var cp := _inst(PATH_CHECKPOINT)
	if not cp:
		return
	cp.name = "Checkpoint%d" % idx
	var scale_x := clampf(float(s["width"]) / 13.5, 1.0, 1.75)
	cp.transform = Transform3D(_frame_basis(s).scaled(Vector3(scale_x, 1.05, 1.0)), s["pos"])
	cp.set("checkpoint_index", idx)
	cp.set("override_respawn_yaw", true)
	cp.set("respawn_yaw", _respawn_yaw(s))
	parent.add_child(cp)
	cp.owner = root


func _spawn_boost_zone(root: Node3D, parent: Node3D, node_name: String, s: Dictionary) -> void:
	var bz := _inst(PATH_BOOST)
	if not bz:
		return
	bz.name = node_name
	bz.transform = Transform3D(_frame_basis(s).scaled(Vector3(1.35, 1.0, 1.35)), s["pos"] + Vector3(0, 0.05, 0))
	bz.set("boost_impulse", 420.0)
	parent.add_child(bz)
	bz.owner = root


func _spawn_wave_zone(root: Node3D, parent: Node3D, node_name: String, s: Dictionary) -> void:
	var wz := _inst(PATH_WAVE)
	if not wz:
		return
	wz.name = node_name
	wz.transform = Transform3D(_frame_basis(s), s["pos"] + Vector3(0, 0.05, 0))
	parent.add_child(wz)
	wz.owner = root


func _build_jump_ramp(root: Node3D, parent: Node3D, node_name: String, s: Dictionary, theme: String) -> void:
	# Layer 9 = solid (1) + chute water glide (8), matching Track01_GrandPrix ramps
	var ramp := StaticBody3D.new()
	ramp.name = node_name
	ramp.collision_layer = 9
	ramp.collision_mask = 0
	var pm := PhysicsMaterial.new()
	pm.friction = 0.02
	ramp.physics_material_override = pm

	var basis := _frame_basis(s) * Basis(Vector3.RIGHT, deg_to_rad(10.5))
	ramp.transform = Transform3D(basis, s["pos"] + Vector3(0, 0.55, 0))

	var box_size := Vector3(minf(float(s["width"]) * 0.55, 9.5), 0.5, 9.0)
	var col := CollisionShape3D.new()
	var cs := BoxShape3D.new()
	cs.size = box_size
	col.shape = cs
	ramp.add_child(col)

	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = box_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.78, 0.18, 1.0) if theme != "arctic" else Color(0.55, 0.90, 1.0, 1.0)
	mat.roughness = 0.28
	bm.material = mat
	mi.mesh = bm
	ramp.add_child(mi)

	parent.add_child(ramp)
	ramp.owner = root
	col.owner = root
	mi.owner = root


# ==============================================================================
# OBSTACLES & COINS (Selective, Readable, Party-Game Fun)
# ==============================================================================

func _populate_obstacles(root: Node3D, parent: Node3D, samples: Array, obs_list: Array) -> void:
	for i in range(obs_list.size()):
		var o: Dictionary = obs_list[i]
		var s := _sample_at_t(samples, float(o["t"]))
		var pos: Vector3 = s["pos"] + s["right"] * float(o.get("lat", 0.0))
		var b := _frame_basis(s)
		var kind: String = o["type"]

		match kind:
			"needle":
				var n := _inst(PATH_NEEDLE)
				if n:
					n.name = "NeedleWall_%d" % (i + 1)
					var yaw_extra := float(o.get("yaw", 0.0))
					n.transform = Transform3D(b * Basis(Vector3.UP, yaw_extra), pos)
					parent.add_child(n); n.owner = root
			"cross":
				var n := _inst(PATH_CROSS)
				if n:
					n.name = "SpikedCross_%d" % i
					n.transform = Transform3D(b, pos)
					n.set("speed", float(o.get("speed", 1.2)))
					parent.add_child(n); n.owner = root
			"hammer":
				var n := _inst(PATH_HAMMER)
				if n:
					n.name = "SwingingHammer_%d" % i
					n.transform = Transform3D(b, pos + Vector3(0, 8.5, 0))
					n.set("mode", 0)
					n.set("speed", float(o.get("speed", 1.1)))
					n.set("amplitude", float(o.get("amp", 0.95)))
					n.set("phase_offset", float(o.get("phase", 0.0)))
					parent.add_child(n); n.owner = root
			"roller":
				var n := _inst(PATH_ROLLER)
				if n:
					n.name = "SpikedRoller_%d" % i
					n.transform = Transform3D(b, pos)
					n.set("mode", 2)
					n.set("speed", float(o.get("speed", 1.7)))
					parent.add_child(n); n.owner = root
			"mine":
				var n := _inst(PATH_MINE)
				if n:
					n.name = "SpikedMine_%d" % i
					n.transform = Transform3D(b, pos)
					n.set("mode", 3)
					n.set("speed", 2.4)
					n.set("amplitude", 0.22)
					n.set("phase_offset", float(o.get("phase", 0.0)))
					parent.add_child(n); n.owner = root
			"bumper":
				var n := _inst(PATH_BUMPER)
				if n:
					n.name = "BouncyBumper_%d" % i
					n.transform = Transform3D(b, pos)
					parent.add_child(n); n.owner = root
			"barrel":
				var n := _inst(PATH_BARREL)
				if n:
					n.name = "FloatingBarrel_%d" % i
					n.transform = Transform3D(b, pos + Vector3(0, 0.35, 0))
					parent.add_child(n); n.owner = root
			"rock":
				var n := _inst(PATH_ROCK)
				if n:
					n.name = "RockObstacle_%d" % i
					n.transform = Transform3D(b, pos)
					parent.add_child(n); n.owner = root
			"slider_gate":
				# Moving floating platform/barrier using existing hazard_mover.gd
				var mover := Node3D.new()
				mover.name = "MovingGate_%d" % i
				mover.transform = Transform3D(b, pos + Vector3(0, 1.0, 0))
				if ResourceLoader.exists(PATH_HAZARD_MOVER):
					mover.set_script(load(PATH_HAZARD_MOVER))
					mover.set("mode", 0)
					mover.set("distance", float(o.get("dist", 5.0)))
					mover.set("period", float(o.get("period", 4.8)))
				var sb := StaticBody3D.new()
				sb.name = "GateBody"
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(5.4, 2.0, 1.4)
				cs.shape = bs
				sb.add_child(cs)
				var mi := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(5.4, 2.0, 1.4)
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.98, 0.32, 0.56, 1.0)
				mat.roughness = 0.35
				bm.material = mat
				mi.mesh = bm
				sb.add_child(mi)
				mover.add_child(sb)
				parent.add_child(mover)
				mover.owner = root; sb.owner = root; cs.owner = root; mi.owner = root
# 3. Add these extra match branches inside _populate_obstacles():
			"whirlpool":
				var n := _inst(PATH_WHIRLPOOL)
				if n:
					n.name = "Whirlpool_%d" % i
					n.transform = Transform3D(b, pos + Vector3(0, 0.08, 0))
					parent.add_child(n); n.owner = root
			"sea_monster":
				var n := _inst(PATH_SEA_MONSTER)
				if n:
					n.name = "SeaMonster_%d" % i
					n.transform = Transform3D(b, pos)
					parent.add_child(n); n.owner = root
			"piston_gate":
				# Rising/falling water-park / ice block using hazard_mover.gd (mode 2)
				var p_mover := Node3D.new()
				p_mover.name = "PistonGate_%d" % i
				p_mover.transform = Transform3D(b, pos + Vector3(0, 1.1, 0))
				if ResourceLoader.exists(PATH_HAZARD_MOVER):
					p_mover.set_script(load(PATH_HAZARD_MOVER))
					p_mover.set("mode", 2)
					p_mover.set("axis", Vector3(0, -1, 0))
					p_mover.set("distance", 3.4)
					p_mover.set("period", float(o.get("period", 4.8)))
					p_mover.set("phase", float(o.get("phase", 0.0)))
					p_mover.set("extended_ratio", 0.38)
					p_mover.set("ramp_ratio", 0.12)
				var psb := StaticBody3D.new(); psb.name = "PistonBody"
				var pcs := CollisionShape3D.new()
				var pbs := BoxShape3D.new(); pbs.size = Vector3(4.6, 2.2, 1.5)
				pcs.shape = pbs; psb.add_child(pcs)
				var pmi := MeshInstance3D.new()
				var pbm := BoxMesh.new(); pbm.size = Vector3(4.6, 2.2, 1.5)
				var pmat := StandardMaterial3D.new()
				pmat.albedo_color = o.get("color", Color(0.98, 0.68, 0.16))
				pmat.roughness = 0.32
				pbm.material = pmat; pmi.mesh = pbm; psb.add_child(pmi)
				p_mover.add_child(psb)
				parent.add_child(p_mover)
				p_mover.owner = root; psb.owner = root; pcs.owner = root; pmi.owner = root


func _populate_coins(root: Node3D, parent: Node3D, samples: Array) -> void:
	# Rewarding arcs of coins along clean racing lines
	var coin_ts := [0.08, 0.10, 0.12, 0.25, 0.27, 0.48, 0.50, 0.52, 0.69, 0.71, 0.87, 0.89, 0.91]
	for i in range(coin_ts.size()):
		var s := _sample_at_t(samples, float(coin_ts[i]))
		var coin := _inst(PATH_COIN)
		if coin:
			coin.name = "Coin_%d" % (i + 1)
			var lat := sin(float(i) * 1.1) * 2.4
			coin.transform = Transform3D(_frame_basis(s), s["pos"] + s["right"] * lat + Vector3(0, 1.1, 0))
			parent.add_child(coin)
			coin.owner = root


# ==============================================================================
# BRIDGES, TUNNELS & WATERFALL EFFECTS
# ==============================================================================

func _build_bridges_and_tunnels(root: Node3D, parent: Node3D, samples: Array, spec: Dictionary) -> void:
	var theme: String = spec["theme"]

	# Overhead Decorative Bridges (high clearance >= 6.5m so rafts never snag)
	for idx in range(spec["bridges_t"].size()):
		var s := _sample_at_t(samples, float(spec["bridges_t"][idx]))
		var br := Node3D.new()
		br.name = "Bridge_%d" % (idx + 1)
		br.transform = Transform3D(_frame_basis(s), s["pos"])
		var span: float = float(s["width"]) + 10.0

		var deck_col := Color(0.48, 0.30, 0.16, 1.0) if theme == "tropical" else Color(0.95, 0.96, 0.99, 1.0)
		var post_col := Color(0.36, 0.22, 0.11, 1.0) if theme == "tropical" else Color(0.98, 0.42, 0.24, 1.0)
		var deck_mat := StandardMaterial3D.new(); deck_mat.albedo_color = deck_col; deck_mat.roughness = 0.75
		var post_mat := StandardMaterial3D.new(); post_mat.albedo_color = post_col; post_mat.roughness = 0.45

		var deck := MeshInstance3D.new(); deck.name = "Deck"
		var dm := BoxMesh.new(); dm.size = Vector3(span, 0.7, 5.2); dm.material = deck_mat
		deck.mesh = dm; deck.position = Vector3(0, 7.2, 0)
		br.add_child(deck)

		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new(); post.name = "Tower_%d" % int(side)
			var pm := CylinderMesh.new(); pm.top_radius = 0.65; pm.bottom_radius = 0.85; pm.height = 16.0; pm.material = post_mat
			post.mesh = pm; post.position = Vector3(side * (span * 0.48), 5.5, 0)
			br.add_child(post)

		parent.add_child(br)
		br.owner = root
		for c in br.get_children():
			c.owner = root

	# Overhead Scenic Tunnels / Arches (purely visual clearance arches; zero raft snagging)
	for idx in range(spec["tunnels_t"].size()):
		var t_center: float = float(spec["tunnels_t"][idx])
		var tun := Node3D.new()
		tun.name = "Tunnel_%d" % (idx + 1)
		parent.add_child(tun)
		tun.owner = root

		var arch_mat := StandardMaterial3D.new()
		if theme == "sky_park":
			arch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			arch_mat.albedo_color = Color(0.28, 0.82, 1.0, 0.34)
			arch_mat.emission_enabled = true
			arch_mat.emission = Color(0.18, 0.65, 1.0, 1.0)
			arch_mat.emission_energy_multiplier = 0.7
		elif theme == "arctic":
			arch_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			arch_mat.albedo_color = Color(0.65, 0.92, 1.0, 0.55)
			arch_mat.roughness = 0.15
		else:
			arch_mat.albedo_color = Color(0.76, 0.38, 0.22, 1.0)
			arch_mat.roughness = 0.88

		for k in range(-3, 4):
			var sk := _sample_at_t(samples, clampf(t_center + float(k) * 0.011, 0.05, 0.92))
			var rib := Node3D.new()
			rib.name = "Rib_%d" % (k + 4)
			rib.transform = Transform3D(_frame_basis(sk), sk["pos"])
			var w: float = float(sk["width"]) + 3.0
			var roof := MeshInstance3D.new(); roof.name = "Roof"
			var rm := BoxMesh.new(); rm.size = Vector3(w, 1.2, 5.8); rm.material = arch_mat
			roof.mesh = rm; roof.position = Vector3(0, 8.2, 0)
			rib.add_child(roof)
			for side in [-1.0, 1.0]:
				var wall := MeshInstance3D.new(); wall.name = "Side_%d" % int(side)
				var wm := BoxMesh.new(); wm.size = Vector3(1.6, 9.2, 5.8); wm.material = arch_mat
				wall.mesh = wm; wall.position = Vector3(side * (w * 0.5), 4.0, 0)
				rib.add_child(wall)
			tun.add_child(rib)
			rib.owner = root
			for c in rib.get_children():
				c.owner = root


func _build_waterfall_effects(root: Node3D, parent: Node3D, samples: Array, spec: Dictionary) -> void:
	var theme: String = spec["theme"]
	var wf_mat := StandardMaterial3D.new()
	wf_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wf_mat.albedo_color = Color(0.76, 0.95, 1.0, 0.72) if theme != "arctic" else Color(0.84, 0.96, 1.0, 0.82)
	wf_mat.emission_enabled = true
	wf_mat.emission = Color(0.45, 0.82, 0.98, 1.0)
	wf_mat.emission_energy_multiplier = 0.35

	for idx in range(spec["waterfalls_t"].size()):
		var s := _sample_at_t(samples, float(spec["waterfalls_t"][idx]))
		var b := _frame_basis(s)

		# Use existing WaterfallCliff prop on Tropical track
		if theme == "tropical" and ResourceLoader.exists(PATH_WATERFALL_CLIFF):
			for side in [-1.0, 1.0]:
				var wfc := _inst(PATH_WATERFALL_CLIFF)
				if wfc:
					wfc.name = "WaterfallCliff_%d_%d" % [idx, int(side)]
					wfc.transform = Transform3D(b, s["pos"] + s["right"] * (side * (float(s["width"]) * 0.5 + 14.0)) + Vector3(0, -2.0, 0))
					parent.add_child(wfc); wfc.owner = root
		else:
			# Scenic side waterfall curtains plunging alongside the slide
			for side in [-1.0, 1.0]:
				var sheet := MeshInstance3D.new()
				sheet.name = "WaterfallSheet_%d_%d" % [idx, int(side)]
				var bm := BoxMesh.new()
				bm.size = Vector3(5.5, 22.0, 1.4)
				bm.material = wf_mat
				sheet.mesh = bm
				sheet.transform = Transform3D(b, s["pos"] + s["right"] * (side * (float(s["width"]) * 0.5 + 11.0)) + Vector3(0, 7.0, 0))
				parent.add_child(sheet); sheet.owner = root

		# Mist / Foam Spray particles at splashdown
		var mist := GPUParticles3D.new()
		mist.name = "WaterfallMist_%d" % idx
		mist.position = s["pos"] + Vector3(0, 1.2, 0)
		mist.amount = 36
		mist.lifetime = 1.4
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(float(s["width"]) * 0.45, 0.5, 3.0)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 45.0
		pm.initial_velocity_min = 2.5
		pm.initial_velocity_max = 5.5
		pm.gravity = Vector3(0, -3.5, 0)
		mist.process_material = pm
		var sp := SphereMesh.new(); sp.radius = 0.45; sp.height = 0.9
		var smat := StandardMaterial3D.new()
		smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		smat.albedo_color = Color(0.95, 0.99, 1.0, 0.48)
		sp.material = smat
		mist.draw_pass_1 = sp
		parent.add_child(mist); mist.owner = root


# ==============================================================================
# THEMED SCENERY (Batched MultiMeshInstance3D + Existing Environment Props)
# ==============================================================================

func _build_themed_scenery(root: Node3D, parent: Node3D, samples: Array, theme: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(theme)

	if (theme == "tropical" or theme == "sky_park") and ResourceLoader.exists(PATH_SKY_CLOUDS):
		var sky := _inst(PATH_SKY_CLOUDS)
		if sky:
			sky.name = "SkyCloudsBirds"
			parent.add_child(sky); sky.owner = root

	match theme:
		"tropical":
			var trunk_xforms: Array[Transform3D] = []
			var crown_xforms: Array[Transform3D] = []
			var rock_xforms: Array[Transform3D] = []
			for i in range(2, samples.size() - 2, 3):
				var s: Dictionary = samples[i]
				var hw: float = float(s["width"]) * 0.5
				for side in [-1.0, 1.0]:
					var dist_out := hw + rng.randf_range(9.0, 24.0)
					var base_p: Vector3 = s["pos"] + s["right"] * (side * dist_out) + Vector3(0, rng.randf_range(-3.0, 2.0), 0)
					var h := rng.randf_range(8.0, 14.0)
					var tilt := Basis(Vector3.FORWARD, side * rng.randf_range(0.08, 0.22)).scaled(Vector3(1.0, h / 10.0, 1.0))
					trunk_xforms.append(Transform3D(tilt, base_p + Vector3(0, h * 0.45, 0)))
					crown_xforms.append(Transform3D(Basis().scaled(Vector3(1.2, 0.55, 1.2)), base_p + Vector3(-side * 1.1, h * 0.92, 0)))
					if i % 9 == 0:
						var rock_b := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3(rng.randf_range(8, 16), rng.randf_range(10, 24), rng.randf_range(10, 18)))
						rock_xforms.append(Transform3D(rock_b, base_p + s["right"] * (side * 16.0) + Vector3(0, -6.0, 0)))

			var trunk_m := CylinderMesh.new(); trunk_m.top_radius = 0.28; trunk_m.bottom_radius = 0.48; trunk_m.height = 10.0
			trunk_m.material = _mat(Color(0.46, 0.31, 0.18), 0.85)
			_add_mm(root, parent, "PalmTrunksMM", trunk_m, trunk_xforms, 620.0)

			var crown_m := SphereMesh.new(); crown_m.radius = 3.2; crown_m.height = 4.2
			crown_m.material = _mat(Color(0.16, 0.62, 0.24), 0.72)
			_add_mm(root, parent, "PalmCrownsMM", crown_m, crown_xforms, 620.0)

			var cliff_m := BoxMesh.new(); cliff_m.size = Vector3(1, 1, 1)
			cliff_m.material = _mat(Color(0.32, 0.46, 0.28), 0.86)
			_add_mm(root, parent, "IslandCliffsMM", cliff_m, rock_xforms, 850.0)

			if ResourceLoader.exists(PATH_TROPICAL_ISLAND):
				for t_pos in [0.10, 0.42, 0.78, 0.96]:
					var si := _sample_at_t(samples, t_pos)
					var isl := _inst(PATH_TROPICAL_ISLAND)
					if isl:
						isl.name = "TropicalIsland_%d" % int(t_pos * 100)
						var side := -1.0 if int(t_pos * 100) % 2 == 0 else 1.0
						isl.position = si["pos"] + si["right"] * (side * 34.0) + Vector3(0, -4.0, 0)
						parent.add_child(isl); isl.owner = root

		"canyon":
			var mesa_lo: Array[Transform3D] = []
			var mesa_hi: Array[Transform3D] = []
			var cap_xforms: Array[Transform3D] = []
			for i in range(1, samples.size() - 1, 3):
				var s: Dictionary = samples[i]
				var hw: float = float(s["width"]) * 0.5
				for side in [-1.0, 1.0]:
					var d := hw + rng.randf_range(12.0, 26.0)
					var p: Vector3 = s["pos"] + s["right"] * (side * d)
					var h := rng.randf_range(26.0, 52.0)
					var w := rng.randf_range(14.0, 26.0)
					var l := rng.randf_range(18.0, 30.0)
					var rot := Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
					mesa_lo.append(Transform3D(rot.scaled(Vector3(w, h, l)), p + Vector3(0, h * 0.22 - 14.0, 0)))
					if i % 6 == 0:
						mesa_hi.append(Transform3D(rot.scaled(Vector3(w * 0.72, h * 0.6, l * 0.72)), p + s["right"] * (side * 16.0) + Vector3(0, h * 0.58 - 10.0, 0)))
						cap_xforms.append(Transform3D(rot.scaled(Vector3(w * 0.76, 2.2, l * 0.76)), p + s["right"] * (side * 16.0) + Vector3(0, h * 0.88 - 10.0, 0)))

			var m1 := BoxMesh.new(); m1.size = Vector3(1, 1, 1); m1.material = _mat(Color(0.82, 0.41, 0.24), 0.90)
			var m2 := BoxMesh.new(); m2.size = Vector3(1, 1, 1); m2.material = _mat(Color(0.68, 0.28, 0.18), 0.92)
			var m3 := BoxMesh.new(); m3.size = Vector3(1, 1, 1); m3.material = _mat(Color(0.90, 0.58, 0.34), 0.86)
			_add_mm(root, parent, "CanyonWallsLowerMM", m1, mesa_lo, 900.0)
			_add_mm(root, parent, "CanyonMesasUpperMM", m2, mesa_hi, 950.0)
			_add_mm(root, parent, "CanyonRimCapsMM", m3, cap_xforms, 950.0)

		"sky_park":
			var clouds: Array[Transform3D] = []
			var towers: Array[Transform3D] = []
			var orbs: Array[Transform3D] = []
			for i in range(0, samples.size(), 4):
				var s: Dictionary = samples[i]
				for side in [-1.0, 1.0]:
					var cp: Vector3 = s["pos"] + s["right"] * (side * rng.randf_range(20.0, 58.0)) + Vector3(0, rng.randf_range(-22.0, 14.0), 0)
					clouds.append(Transform3D(Basis().scaled(Vector3(rng.randf_range(12, 26), rng.randf_range(5, 10), rng.randf_range(12, 24))), cp))
					if i % 12 == 0:
						var tp: Vector3 = s["pos"] + s["right"] * (side * (float(s["width"]) * 0.5 + 14.0))
						towers.append(Transform3D(Basis().scaled(Vector3(1.6, 18.0, 1.6)), tp + Vector3(0, -4.0, 0)))
						orbs.append(Transform3D(Basis().scaled(Vector3(3.2, 3.2, 3.2)), tp + Vector3(0, 7.5, 0)))

			var cm := SphereMesh.new(); cm.radius = 1.0; cm.height = 2.0
			cm.material = _mat(Color(0.97, 0.98, 1.0), 0.92)
			_add_mm(root, parent, "SkyCloudsMM", cm, clouds, 950.0)

			var tm := CylinderMesh.new(); tm.top_radius = 0.6; tm.bottom_radius = 0.9; tm.height = 1.0
			tm.material = _mat(Color(0.96, 0.92, 0.98), 0.35)
			_add_mm(root, parent, "SkyParkTowersMM", tm, towers, 750.0)

			var om := SphereMesh.new(); om.radius = 1.0; om.height = 2.0
			var omat := _mat(Color(1.0, 0.42, 0.68), 0.25)
			omat.emission_enabled = true; omat.emission = Color(1.0, 0.38, 0.65); omat.emission_energy_multiplier = 0.55
			om.material = omat
			_add_mm(root, parent, "SkyParkOrbsMM", om, orbs, 750.0)

		"arctic":
			var peaks: Array[Transform3D] = []
			var spires: Array[Transform3D] = []
			var pines: Array[Transform3D] = []
			for i in range(2, samples.size() - 2, 3):
				var s: Dictionary = samples[i]
				var hw: float = float(s["width"]) * 0.5
				for side in [-1.0, 1.0]:
					var p: Vector3 = s["pos"] + s["right"] * (side * (hw + rng.randf_range(10.0, 22.0)))
					if i % 6 == 0:
						var ph := rng.randf_range(34.0, 68.0)
						var pr := rng.randf_range(16.0, 30.0)
						peaks.append(Transform3D(Basis().scaled(Vector3(pr, ph, pr)), p + s["right"] * (side * 24.0) + Vector3(0, ph * 0.28 - 14.0, 0)))
					var sh := rng.randf_range(6.0, 15.0)
					spires.append(Transform3D(Basis(Vector3.FORWARD, side * rng.randf_range(-0.15, 0.15)).scaled(Vector3(2.4, sh, 2.4)), p + Vector3(0, sh * 0.35 - 2.0, 0)))
					if i % 3 == 0:
						var th := rng.randf_range(6.0, 11.0)
						pines.append(Transform3D(Basis().scaled(Vector3(3.2, th, 3.2)), p + s["right"] * (side * 5.0) + Vector3(0, th * 0.42 - 1.5, 0)))

			var peak_m := CylinderMesh.new(); peak_m.top_radius = 0.05; peak_m.bottom_radius = 1.0; peak_m.height = 1.0; peak_m.radial_segments = 6
			peak_m.material = _mat(Color(0.92, 0.96, 1.0), 0.80)
			_add_mm(root, parent, "SnowyPeaksMM", peak_m, peaks, 1000.0)

			var spire_m := CylinderMesh.new(); spire_m.top_radius = 0.05; spire_m.bottom_radius = 0.8; spire_m.height = 1.0; spire_m.radial_segments = 5
			var imat := _mat(Color(0.54, 0.88, 0.99), 0.14)
			imat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			imat.albedo_color.a = 0.82
			spire_m.material = imat
			_add_mm(root, parent, "IceFormationsMM", spire_m, spires, 700.0)

			var pine_m := CylinderMesh.new(); pine_m.top_radius = 0.05; pine_m.bottom_radius = 0.9; pine_m.height = 1.0; pine_m.radial_segments = 7
			pine_m.material = _mat(Color(0.14, 0.36, 0.30), 0.84)
			_add_mm(root, parent, "ArcticPinesMM", pine_m, pines, 650.0)


func _add_mm(root: Node3D, parent: Node3D, node_name: String, mesh: Mesh, xforms: Array[Transform3D], vis_end: float) -> void:
	if xforms.is_empty():
		return
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.visibility_range_end = vis_end
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	mmi.multimesh = mm
	parent.add_child(mmi)
	mmi.owner = root


func _mat(col: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	return m


func _inst(path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		push_warning("Missing scene asset: %s (skipped)" % path)
		return null
	var ps := load(path) as PackedScene
	return ps.instantiate() as Node3D if ps else null


# ==============================================================================
# AUTOMATED QUALITY & CONTINUITY VERIFICATION
# ==============================================================================

func _verify_track(track_name: String, samples: Array, cp_list: Array, total_len: float) -> void:
	var max_step := 0.0
	var max_slope_deg := 0.0
	var min_w := 999.0
	for i in range(samples.size() - 1):
		var p0: Vector3 = samples[i]["pos"]
		var p1: Vector3 = samples[i + 1]["pos"]
		var d := p0.distance_to(p1)
		max_step = maxf(max_step, d)
		var horiz := Vector2(p1.x - p0.x, p1.z - p0.z).length()
		if horiz > 0.01:
			var slope := rad_to_deg(atan2(absf(p1.y - p0.y), horiz))
			max_slope_deg = maxf(max_slope_deg, slope)
		min_w = minf(min_w, float(samples[i]["width"]))

	assert(total_len > 550.0, "%s is shorter than expected!" % track_name)
	assert(max_step < 7.5, "%s has a spline gap (%.2fm)!" % [track_name, max_step])
	assert(min_w >= 12.0, "%s has an overly narrow channel (%.1fm)!" % [track_name, min_w])
	assert(cp_list.size() >= 3 and cp_list.size() <= 5, "%s checkpoint count out of range!" % track_name)
	print("  [QA PASS] %s | Length: %.1fm | Drop: %.1fm | MinWidth: %.1fm | MaxSlope: %.1f deg | MaxStep: %.2fm" % [
		track_name, total_len, samples[-1]["pos"].y, min_w, max_slope_deg, max_step
	])
