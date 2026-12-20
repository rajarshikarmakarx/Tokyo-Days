shader_type spatial;
render_mode diffuse_toon, specular_toon;

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float roughness_val : hint_range(0.0, 1.0) = 0.75;
uniform vec4 rim_color : source_color = vec4(1.0, 0.98, 0.9, 1.0);
uniform float rim_strength : hint_range(0.0, 1.0) = 0.18;
uniform vec4 emission_color : source_color = vec4(1.0, 0.82, 0.48, 1.0);
uniform float emission_energy : hint_range(0.0, 5.0) = 0.0;

void fragment() {
	ALBEDO = albedo_color.rgb;
	ROUGHNESS = roughness_val;
	EMISSION = emission_color.rgb * emission_energy;
}

void light() {
	float ndotl = dot(NORMAL, LIGHT);
	float cel = smoothstep(-0.08, 0.08, ndotl);
	vec3 lit = mix(vec3(0.55), vec3(1.0), cel);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * lit * 0.42;

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += rim_color.rgb * fresnel * rim_strength * ATTENUATION * LIGHT_COLOR * 0.25;
}
