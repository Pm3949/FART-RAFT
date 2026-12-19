class_name TrackCatalog
extends RefCounted
## One place that lists every playable track, in menu order.
## Builds TrackDefinition resources at runtime, so no hand-written .tres files are needed.

## Folder that contains the Track*.tscn scenes. Change this if yours live elsewhere.
const TRACK_DIR: String = "res://scenes/tracks/"

## Original hand-made tracks (kept empty; only Fart Together sky-chute tracks active).
const LEGACY_TRACKS: PackedStringArray = []

## Active Fart Together sky-chute tracks: [file, id, name, subtitle, difficulty]
const NEW_TRACKS: Array = [
	["Track01_TropicalWaterfallAdventure.tscn", "track_01_tropical_waterfall_adventure", "Tropical Waterfall Adventure", "Lush tropical island with twin cascades, wooden bridges & 360-deg emerald spiral!", 1],
	["Track02_CanyonRush.tscn", "track_02_canyon_rush", "Canyon Rush", "Massive red-rock canyon with cobalt-teal rapids, pendulum gorge & canyon plunge!", 2],
	["Track03_SkyHighWaterPark.tscn", "track_03_sky_high_water_park", "Sky-High Water Park", "Floating sky park with glowing sky tunnel, double-twist slide & mega sky-drop!", 3],
	["Track04_FrozenArcticRapids.tscn", "track_04_frozen_arctic_rapids", "Frozen Arctic Rapids", "Snowy mountains & glacial ice with frost cavern narrows, polar jump & avalanche descent!", 4],
]


static func build_all() -> Array[TrackDefinition]:
	var result: Array[TrackDefinition] = []
	for i: int in range(NEW_TRACKS.size()):
		var def: TrackDefinition = _make_definition(NEW_TRACKS[i])
		if def:
			result.append(def)
	return result


static func _make_definition(entry: Array) -> TrackDefinition:
	var scene_path: String = TRACK_DIR + str(entry[0])
	if not ResourceLoader.exists(scene_path):
		push_warning("TrackCatalog: scene not found '%s'." % scene_path)
		return null
	var def := TrackDefinition.new()
	def.track_scene = load(scene_path) as PackedScene
	def.track_id = str(entry[1])
	def.track_name = str(entry[2])
	def.subtitle = str(entry[3])
	def.difficulty = int(entry[4])
	def.spawn_position = Vector3(0.0, 0.55, 0.0)
	def.spawn_rotation_y = 0.0
	return def
