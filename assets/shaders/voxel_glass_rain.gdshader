shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 glass_tint : source_color = vec4(0.18, 0.30, 0.42, 0.86);
global uniform float voxel_wetness;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = glass_tint.rgb;
	float rough = 0.08;

	// Pixelated animated rain streaks on vehicle glass during rain
	if (voxel_wetness > 0.05) {
		vec2 px = floor(vec2(v_world_pos.x + v_world_pos.z, v_world_pos.y * 0.65 + TIME * 1.4) * 16.0);
		float streak = step(0.88, fract(sin(dot(px, vec2(12.9898, 78.233))) * 43758.5453));
		col = mix(col, vec3(0.75, 0.88, 0.98), streak * voxel_wetness * 0.65);
		rough = mix(0.08, 0.03, voxel_wetness);
	}

	ALBEDO = col;
	ALPHA = glass_tint.a;
	ROUGHNESS = rough;
	METALLIC = 0.2;
}
