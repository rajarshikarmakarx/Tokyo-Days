shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform sampler2D atlas_albedo : source_color, filter_nearest;
uniform sampler2D atlas_normal : hint_normal, filter_nearest;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

uniform vec2 tile_coord = vec2(8.0, 1.0);
uniform float atlas_grid_size = 16.0;
uniform vec4 shallow_color : source_color = vec4(0.18, 0.58, 0.72, 0.74);
uniform vec4 deep_color : source_color = vec4(0.06, 0.28, 0.44, 0.92);
uniform vec4 foam_color : source_color = vec4(0.92, 0.97, 1.0, 0.95);
uniform float wave_amplitude : hint_range(0.0, 0.15) = 0.032;
uniform float refraction_strength : hint_range(0.0, 0.06) = 0.014;
uniform float foam_depth : hint_range(0.05, 1.0) = 0.36;

global uniform float voxel_wetness;
global uniform int voxel_season_index;

varying vec3 v_world_pos;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Gentle wave only on upper water vertices
	if (NORMAL.y > 0.5) {
		float w1 = sin(wp.x * 1.45 + TIME * 1.7) * cos(wp.z * 0.95 - TIME * 1.25);
		float w2 = cos(wp.x * 0.8 - wp.z * 1.35 + TIME * 2.1);
		VERTEX.y += (w1 * 0.65 + w2 * 0.35) * wave_amplitude;
	}
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Snap flow coordinates to 16px/meter pixel grid for crisp Minecraft-style water
	float flow_t = floor(TIME * 7.0) / 7.0;
	vec2 px_uv_a = floor((v_world_pos.xz + vec2(0.0, flow_t * 0.55)) * 16.0) / 16.0;
	vec2 px_uv_b = floor((v_world_pos.xz * 1.0 + vec2(flow_t * 0.28, -flow_t * 0.35)) * 16.0) / 16.0;

	float inv_grid = 1.0 / atlas_grid_size;
	vec2 origin = tile_coord / atlas_grid_size;
	vec2 pad = vec2(0.0005);
	vec2 atlas_uv_a = origin + pad + fract(px_uv_a) * (vec2(inv_grid) - pad * 2.0);
	vec2 atlas_uv_b = origin + pad + fract(px_uv_b) * (vec2(inv_grid) - pad * 2.0);

	vec3 tex_a = texture(atlas_albedo, atlas_uv_a).rgb;
	vec3 tex_b = texture(atlas_albedo, atlas_uv_b).rgb;
	vec3 n_a = texture(atlas_normal, atlas_uv_a).rgb * 2.0 - 1.0;
	vec3 n_b = texture(atlas_normal, atlas_uv_b).rgb * 2.0 - 1.0;
	vec2 wave_n = (n_a.xy + n_b.xy) * 0.5;

	// Depth buffer comparison for edge foam and water thickness absorption
	float raw_depth = texture(depth_tex, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw_depth);
	vec4 bg_view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	bg_view.xyz /= max(bg_view.w, 0.0001);
	float water_thickness = clamp(-bg_view.z - (-VERTEX.z), 0.0, 6.0);
	float depth_t = clamp(water_thickness / 1.8, 0.0, 1.0);

	// Screen-space refraction through pixelated wave normals
	vec2 refr_uv = clamp(SCREEN_UV + wave_n * refraction_strength * clamp(water_thickness, 0.0, 1.0), vec2(0.002), vec2(0.998));
	vec3 refr_bg = texture(screen_tex, refr_uv).rgb;

	vec3 water_tint = mix(shallow_color.rgb, deep_color.rgb, depth_t) * mix(vec3(0.88), vec3(1.18), (tex_a + tex_b) * 0.5);
	// Crisp winter ice chill tint
	if (voxel_season_index == 3) {
		water_tint = mix(water_tint, vec3(0.45, 0.68, 0.84), 0.35);
	}

	float tint_alpha = mix(shallow_color.a, deep_color.a, depth_t);
	vec3 col = mix(refr_bg, water_tint, tint_alpha);

	// Pixelated edge foam near walls, banks, and bridge piers
	float px_hash = fract(sin(dot(px_uv_a * 16.0, vec2(12.9898, 78.233))) * 43758.5453);
	float edge_band = clamp(1.0 - water_thickness / foam_depth, 0.0, 1.0);
	float foam_mask = step(0.48, edge_band * 0.82 + px_hash * 0.32) * step(0.01, edge_band);
	col = mix(col, foam_color.rgb, foam_mask * 0.82);

	// Animated raindrop pixel rings on surface when raining
	if (voxel_wetness > 0.05) {
		vec2 cell = floor(v_world_pos.xz * 2.0);
		float phase = fract(TIME * 2.4 + fract(sin(dot(cell, vec2(41.1, 93.7))) * 1791.3));
		float ring_dist = length(fract(v_world_pos.xz * 2.0) - vec2(0.5));
		float ring = step(abs(ring_dist - phase * 0.42), 0.06) * (1.0 - phase) * voxel_wetness;
		col = mix(col, vec3(0.86, 0.94, 1.0), ring * 0.45);
	}

	// Fresnel reflection boost for shader-pack sky mirror feel
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 3.0);
	NORMAL_MAP = normalize(vec3(wave_n.x * 0.45, wave_n.y * 0.45, 1.0)) * 0.5 + 0.5;
	ALBEDO = col;
	ROUGHNESS = mix(0.07, 0.03, fresnel);
	METALLIC = 0.08;
	SPECULAR = 0.88;
	ALPHA = clamp(mix(0.76, 0.96, max(depth_t, foam_mask)), 0.0, 1.0);
}
