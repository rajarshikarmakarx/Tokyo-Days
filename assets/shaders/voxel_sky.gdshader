shader_type sky;

uniform vec4 sky_top_color : source_color = vec4(0.24, 0.58, 0.92, 1.0);
uniform vec4 sky_horizon_color : source_color = vec4(0.68, 0.85, 0.97, 1.0);
uniform vec4 ground_color : source_color = vec4(0.18, 0.22, 0.24, 1.0);
uniform float cloud_coverage : hint_range(0.0, 1.0) = 0.22;
uniform float night_strength : hint_range(0.0, 1.0) = 0.0;
uniform float sunset_strength : hint_range(0.0, 1.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float up = clamp(dir.y, 0.0, 1.0);

	// Smooth anime sky gradient + warm sunset glow near sun
	vec3 col = mix(sky_horizon_color.rgb, sky_top_color.rgb, pow(up, 0.55));
	if (dir.y < 0.0) {
		col = mix(sky_horizon_color.rgb, ground_color.rgb, clamp(-dir.y * 4.0, 0.0, 1.0));
	}

	// Square pixel sun (LIGHT0)
	if (LIGHT0_ENABLED) {
		vec3 s_dir = normalize(LIGHT0_DIRECTION);
		vec3 s_right = normalize(cross(vec3(0.0, 1.0, 0.001), s_dir));
		vec3 s_up = cross(s_dir, s_right);
		float d_fwd = dot(dir, s_dir);
		if (d_fwd > 0.5) {
			vec2 sun_uv = vec2(dot(dir, s_right), dot(dir, s_up));
			float sq = max(abs(sun_uv.x), abs(sun_uv.y));
			if (sq < 0.055) {
				col = vec3(2.8, 2.5, 2.0);
			} else if (sq < 0.085) {
				col = mix(col, vec3(1.5, 1.05, 0.6), 0.55);
			}
			// Warm sunset horizon scatter toward sun
			float sun_align = pow(max(0.0, d_fwd), 6.0);
			col += vec3(1.0, 0.48, 0.22) * sun_align * (0.25 + sunset_strength * 0.75);
		}
	}

	// Square pixel moon (LIGHT1)
	if (LIGHT1_ENABLED) {
		vec3 m_dir = normalize(LIGHT1_DIRECTION);
		vec3 m_right = normalize(cross(vec3(0.0, 1.0, 0.001), m_dir));
		vec3 m_up = cross(m_dir, m_right);
		if (dot(dir, m_dir) > 0.5) {
			vec2 moon_uv = vec2(dot(dir, m_right), dot(dir, m_up));
			float sq = max(abs(moon_uv.x), abs(moon_uv.y));
			if (sq < 0.042) {
				col = vec3(1.4, 1.5, 1.75);
			}
		}
	}

	// Pixel stars at night
	if (night_strength > 0.05 && dir.y > 0.05) {
		vec2 star_grid = floor((dir.xz / (dir.y + 0.35)) * 42.0);
		float rnd = hash21(star_grid);
		if (rnd > 0.965) {
			float twinkle = 0.65 + 0.35 * sin(TIME * 2.5 + rnd * 40.0);
			col += vec3(0.85, 0.9, 1.0) * night_strength * twinkle * smoothstep(0.05, 0.3, dir.y);
		}
	}

	// Drifting blocky cloud layer
	if (dir.y > 0.04) {
		vec2 cloud_uv = (dir.xz / (dir.y + 0.16)) * 2.2 + vec2(TIME * 0.018, TIME * 0.008);
		vec2 cell = floor(cloud_uv);
		float c_rnd = hash21(cell);
		float threshold = mix(0.84, 0.25, cloud_coverage);
		if (c_rnd > threshold) {
			float fade = smoothstep(0.04, 0.24, dir.y);
			vec3 cloud_col = mix(vec3(0.96, 0.98, 1.0), vec3(1.0, 0.68, 0.45), sunset_strength * 0.8);
			cloud_col = mix(cloud_col, vec3(0.22, 0.26, 0.38), night_strength * 0.85);
			col = mix(col, cloud_col, 0.82 * fade);
		}
	}

	COLOR = col;
}
