extends RefCounted
## Runtime overrides layered over the existing graphics preset. Empty choices
## identify requested features that have no independent control in this build.
const LEVELS := ["Low", "Medium", "High", "Ultra"]
const OFF_LEVELS := ["Off", "Low", "Medium", "High", "Ultra"]
const SWITCH := ["Off", "On"]
const PAGES := {
	"Lighting": [
		["lighting", "Lighting quality", [], "The scene uses authored real-time lights."],
		["gi", "Global illumination quality", OFF_LEVELS, "Screen-space indirect lighting (Forward+)."],
		["shadow", "Shadow quality", LEVELS, "Directional shadow map resolution."],
		["far_shadow", "Far shadow quality", LEVELS, "Maximum distance for directional shadows."],
		["ao", "Ambient occlusion", OFF_LEVELS, "Screen-space ambient occlusion (Forward+)."],
		["soft_shadow", "Soft shadows", ["Off", "Low", "Medium", "High", "Ultra"], "Directional shadow filter softness."],
		["long_shadow", "Long shadows", [], "Shadow length follows the world’s sun angle."],
		["full_ao", "Full-resolution SSAO", SWITCH, "Use full instead of half resolution for ambient occlusion."],
	],
	"Reflections and water": [
		["reflection", "Reflection quality", OFF_LEVELS, "Screen-space reflections for reflective scene materials (Forward+)."],
		["mirror", "Mirror quality", [], "No independent mirror pass."],
		["water_refraction", "Water refraction quality", ["Off", "Low", "Medium", "High"], "One, two or three depth-checked samples through shallow river water (Forward+)."],
		["water_reflection", "Water reflection quality", [], "Water shares the scene reflection pipeline."],
		["water_physics", "Water physics quality", [], "Boat and swimming simulation use a fixed shared surface."],
		["reflection_msaa", "Reflection MSAA", [], "The reflection pass has no independent MSAA."],
	],
	"Atmosphere and effects": [
		["particle", "Particle quality", LEVELS, "Controls rain streak density."],
		["volume_near", "Near volumetric resolution", LEVELS, "Froxel grid width. Requires volumetric lighting."],
		["volume_far", "Far volumetric resolution", LEVELS, "Number of depth slices. Requires volumetric lighting."],
		["volume_light", "Volumetric lighting quality", OFF_LEVELS, "Controls Forward+ volumetric fog and its range."],
		["volume_unlock", "Unlocked volumetric raymarch resolution", [], "The renderer uses a bounded froxel grid."],
		["particle_light", "Particle lighting quality", [], "Rain streaks are unlit."],
	],
	"Geometry and vegetation": [
		["anisotropy", "Anisotropic filtering", ["Off", "2×", "4×", "8×", "16×"], "Filtering for supporting terrain and material textures."],
		["tessellation", "Tessellation quality", [], "World meshes use authored geometry and LOD."],
		["grass_shadow", "Grass shadows", ["Off", "Detail grass", "Base grass", "All grass"], "Choose which grass batches cast shadows."],
		["geometry", "Geometry level of detail", ["1 / 5", "2 / 5", "3 / 5", "4 / 5", "5 / 5"], "Controls when eligible meshes transition to lower detail."],
		["grass", "Grass level of detail", ["1 / 10", "2 / 10", "3 / 10", "4 / 10", "5 / 10", "6 / 10", "7 / 10", "8 / 10", "9 / 10", "10 / 10"], "Scales the draw distances of base and detail grass."],
		["tree", "Tree quality", LEVELS, "Scales draw distance and mesh detail for landscape trees."],
		["parallax", "Parallax occlusion mapping quality", [], "No shared parallax occlusion pass."],
		["decal", "Decal quality", [], "The current project has no global decal quality tier."],
		["fur", "Fur quality", [], "Animals use material-based coats."],
		["tree_tessellation", "Tree tessellation", [], "Trees use fixed authored mesh detail levels."],
	],
}

static func choices(key: String) -> int:
	for page in PAGES.values():
		for row in page:
			if row[0] == key: return row[2].size()
	return 0

static func level(values: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = values.get(key)
	return clampi(value, 0, maxi(0, choices(key) - 1)) if value is int else fallback

static func apply_viewport(viewport: Viewport, values: Dictionary) -> void:
	var default_anisotropy: int = ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level", 2)
	viewport.anisotropic_filtering_level = level(values, "anisotropy", default_anisotropy)

static func apply_world(world: Node, values: Dictionary, preset: int) -> void:
	var softness := level(values, "soft_shadow", -1)
	var default_filter: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality", 2)
	RenderingServer.directional_soft_shadow_filter_set_quality([0, 2, 3, 4, 5][softness] if softness >= 0 else default_filter)
	var shadow := level(values, "shadow", -1)
	var default_size: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size", 4096)
	var target_size: int = [1024, 2048, 4096, 8192][shadow] if shadow >= 0 else default_size
	if _shadow_size != target_size:
		_shadow_size = target_size
		RenderingServer.directional_shadow_atlas_set_size(target_size, ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/16_bits", true))
	var sun := world.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		var far := level(values, "far_shadow", -1)
		sun.directional_shadow_max_distance = [65.0, 100.0, 150.0, 210.0][far] if far >= 0 else [40.0, 80.0, 130.0][preset]
	var rain := world.get_node_or_null("WindRain")
	if rain != null and rain.drops != null:
		var amount: int = [90, 160, 220, 280][level(values, "particle", 3)]
		if rain.drops.amount != amount: rain.drops.amount = amount
	_apply_vegetation(world, values)
	# Effects are unavailable under Compatibility or Mobile.
	if RenderingServer.get_current_rendering_method() != "forward_plus": return
	var river := world.get_node_or_null("RiverDynamics")
	if river != null: river.set_refraction_quality(level(values, "water_refraction", 0))
	var environment_owner := world.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if environment_owner == null or environment_owner.environment == null: return
	var env := environment_owner.environment
	var ao := level(values, "ao", -1)
	var gi := level(values, "gi", -1)
	var reflection := level(values, "reflection", 0)
	var volume := level(values, "volume_light", 0)
	env.ssao_enabled = ao > 0 if ao >= 0 else preset > 0
	env.ssil_enabled = gi > 0 if gi >= 0 else preset == 2
	env.ssr_enabled = reflection > 0
	env.ssr_max_steps = [16, 24, 40, 64, 96][reflection]
	env.volumetric_fog_enabled = volume > 0
	if volume > 0:
		env.volumetric_fog_density = 0.002
		env.volumetric_fog_length = [48.0, 48.0, 64.0, 88.0, 112.0][volume]
	var volume_width: int = [32, 48, 64, 96][level(values, "volume_near", 2)]
	var volume_depth: int = [32, 48, 64, 96][level(values, "volume_far", 2)]
	var volume_size := Vector2i(volume_width, volume_depth)
	if _volume_size != volume_size:
		_volume_size = volume_size
		RenderingServer.environment_set_volumetric_fog_volume_size(volume_width, volume_depth)
	RenderingServer.environment_set_ssao_quality(2 if ao < 0 else ao, level(values, "full_ao", 0) == 0, 0.5, 2, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(2 if gi < 0 else gi, true, 0.5, 4, 50.0, 300.0)

static var _shadow_size := 0
static var _volume_size := Vector2i.ZERO

## Cache only for a world with an explicit vegetation override. Presets do not
## scan or rewrite baked batches, and unrelated settings do not retraverse them.
static func _apply_vegetation(world: Node, values: Dictionary) -> void:
	var levels := Vector3i(level(values, "grass", -1), level(values, "grass_shadow", -1), level(values, "tree", -1))
	var previous: Vector3i = world.get_meta("vegetation_graphics_levels", Vector3i(-1,-1,-1))
	if levels == previous: return
	if not world.has_meta("vegetation_graphics_batches"):
		var batches: Array = []
		for path in ["Landscape/NatureTiles", "WildernessExpansion/NatureTiles"]:
			var tiles := world.get_node_or_null(path)
			if tiles == null: continue
			for node: MultiMeshInstance3D in tiles.find_children("*", "MultiMeshInstance3D", true, false):
				var name_text := String(node.name)
				var kind := 0 if name_text.begins_with("GrassCore") else 1 if name_text.begins_with("GrassDetail") else 2 if name_text.begins_with("BroadleafTrees") else -1
				if kind >= 0:
					batches.append([node, kind, node.visibility_range_end, node.lod_bias, node.cast_shadow])
		world.set_meta("vegetation_graphics_batches", batches)
	world.set_meta("vegetation_graphics_levels", levels)
	for entry: Array in world.get_meta("vegetation_graphics_batches"):
		var batch: MultiMeshInstance3D = entry[0]
		if not is_instance_valid(batch): continue
		var kind: int = entry[1]
		if kind == 2:
			if levels.z == previous.z: continue
			batch.visibility_range_end = entry[2] * ([0.55, 0.72, 0.88, 1.0][levels.z] if levels.z >= 0 else 1.0)
			batch.lod_bias = entry[3] * ([0.25, 0.48, 0.75, 1.0][levels.z] if levels.z >= 0 else 1.0)
		else:
			if levels.x != previous.x:
				batch.visibility_range_end = entry[2] * ([0.55, 0.68, 0.8, 0.9, 1.0, 1.08, 1.16, 1.25, 1.35, 1.5][levels.x] if levels.x >= 0 else 1.0)
			if levels.y != previous.y:
				var casts := levels.y == 3 or (levels.y == 1 and kind == 1) or (levels.y == 2 and kind == 0)
				batch.cast_shadow = entry[4] if levels.y < 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON if casts else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
