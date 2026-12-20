shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Preserved uniforms for full compatibility with existing .tscn materials & NightLightController.gd
uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.78;
uniform vec4 rim_color : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.82, 0.48, 1.0);
uniform float emission_energy : hint_range(0.0, 8.0) = 0.0;

// Voxel atlas & shader-pack parameters
uniform sampler2D atlas_albedo : source_color, filter_nearest;
uniform sampler2D atlas_normal : hint_normal, filter_nearest;
uniform sampler2D atlas_orm : filter_nearest;
uniform sampler2D atlas_emission : source_color, filter_nearest;

uniform bool use_atlas = true;
uniform bool use_world_tile_uv = false;
uniform vec2 tile_coord = vec2(0.0, 0.0);
uniform float atlas_grid_size = 16.0;
uniform bool alpha_cutout = false;
uniform bool use_vertex_ao = true;

uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform int season_index : hint_range(0, 3) = 1;
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform float wind_sway : hint_range(0.0, 1.0) = 0.0;

global uniform float voxel_wetness;
global uniform float voxel_snow_cover;
global uniform int voxel_season_index;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec2 v_tile_origin;

void vertex() {
	vec3 world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (wind_sway > 0.001) {
		float sway_amt = wind_sway * 0.11 * max(0.0, fract(VERTEX.y + 0.05));
		float phase = world_p.x * 1.7 + world_p.z * 1.3 + TIME * 2.4;
		VERTEX.x += sin(phase) * sway_amt;
		VERTEX.z += cos(phase * 0.85) * sway_amt * 0.7;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_tile_origin = use_world_tile_uv ? (tile_coord / atlas_grid_size) : UV2;
}

vec2 compute_local_uv(vec2 base_uv) {
	if (!use_world_tile_uv) {
		return fract(base_uv);
	}
	vec3 an = abs(v_world_normal);
	if (an.y >= an.x && an.y >= an.z) {
		return fract(v_world_pos.xz);
	} else if (an.x >= an.z) {
		return fract(vec2(v_world_pos.z, -v_world_pos.y));
	}
	return fract(vec2(v_world_pos.x, -v_world_pos.y));
}

void fragment() {
	vec3 col = albedo_color.rgb;
	float rough = roughness_val;
	float metal = 0.0;
	float ao = 1.0;
	vec3 em_sample = vec3(0.0);

	if (use_atlas) {
		float inv_grid = 1.0 / atlas_grid_size;
		vec2 local_uv = compute_local_uv(UV);
		// Half-texel inset inside 16x16 tile prevents seam bleeding across atlas borders.
		vec2 pad = vec2(0.00045);
		vec2 atlas_uv = v_tile_origin + pad + local_uv * (vec2(inv_grid) - pad * 2.0);

		vec4 tex_col = texture(atlas_albedo, atlas_uv);
		if (alpha_cutout && tex_col.a < 0.45) {
			discard;
		}
		col *= tex_col.rgb;

		vec3 orm = texture(atlas_orm, atlas_uv).rgb;
		ao *= orm.r;
		rough = orm.g;
		metal = orm.b;

		vec3 n_map = texture(atlas_normal, atlas_uv).rgb;
		NORMAL_MAP = n_map;
		NORMAL_MAP_DEPTH = 0.85;

		em_sample = texture(atlas_emission, atlas_uv).rgb;
	}

	// Baked vertex AO from VoxelBuilder
	if (use_vertex_ao) {
		float v_ao = clamp(COLOR.r, 0.25, 1.0);
		ao *= v_ao;
		col *= mix(0.58, 1.0, v_ao);
	}

	// Crisp Minecraft-style per-face directional value contrast
	vec3 n = normalize(v_world_normal);
	float face_tone = 1.0;
	if (n.y < -0.5) {
		face_tone = 0.50;
	} else if (abs(n.x) > 0.5) {
		face_tone = 0.68;
	} else if (abs(n.z) > 0.5) {
		face_tone = 0.82;
	}
	col *= face_tone;

	// Snow accumulation on upward-facing surfaces
	float eff_snow = max(snow_cover, voxel_snow_cover);
	if (eff_snow > 0.01 && n.y > 0.65) {
		float snow_mask = smoothstep(0.65, 0.9, n.y) * eff_snow;
		float px = fract(floor(v_world_pos.x * 16.0) * 0.13 + floor(v_world_pos.z * 16.0) * 0.29);
		vec3 snow_col = mix(vec3(0.84, 0.89, 0.93), vec3(0.97, 0.98, 1.0), step(0.45, px));
		col = mix(col, snow_col * face_tone, snow_mask);
		rough = mix(rough, 0.84, snow_mask);
		metal = mix(metal, 0.0, snow_mask);
	}

	// Rain wetness: darkens porous surfaces and adds glossy puddle sheen for SSR
	float eff_wet = max(wetness, voxel_wetness);
	if (eff_wet > 0.01) {
		float up_mask = clamp(n.y * 0.75 + 0.25, 0.0, 1.0);
		float puddle_px = step(0.35, fract(sin(dot(floor(v_world_pos.xz * 4.0), vec2(12.9898, 78.233))) * 43758.5453));
		float wet_factor = eff_wet * up_mask;
		col *= mix(1.0, 0.66, wet_factor);
		rough = mix(rough, mix(0.22, 0.06, puddle_px), wet_factor);
	}

	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metal;
	AO = ao;
	AO_LIGHT_AFFECT = 0.65;

	// Emission: either atlas emission mask or NightLightController uniform
	vec3 total_em = em_sample * emission_energy * emission_color.rgb;
	if (length(em_sample) < 0.02 && emission_energy > 0.01) {
		total_em = emission_color.rgb * emission_energy;
	}
	EMISSION = total_em;
}
